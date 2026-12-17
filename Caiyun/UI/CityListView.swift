import SwiftUI
import UIKit
import CoreLocation

struct RecentPlace: Codable, Identifiable, Hashable {
    let name: String
    let address: String?
    let latitude: Double
    let longitude: Double

    var id: String { "\(name)|\(latitude)|\(longitude)" }
}

enum RecentPlaceStore {
    private static let key = "caiyun.recentPlaces.v1"

    static func load() -> [RecentPlace] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let places = try? JSONDecoder().decode([RecentPlace].self, from: data) else {
            return []
        }
        return places
    }

    static func save(_ places: [RecentPlace]) {
        if let data = try? JSONEncoder().encode(places) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

struct CityListView: View {
    @EnvironmentObject private var store: WeatherStore
    @EnvironmentObject private var locationService: LocationService
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var query = ""
    @State private var suggestions: [CitySuggestion] = []
    @State private var searching = false
    @State private var didSearch = false
    @State private var searchTask: Task<Void, Never>?

    @State private var locating = false
    @State private var locationError: String?
    @State private var locationDenied = false

    @State private var editMode: EditMode = .inactive
    @State private var renamingCity: SavedCity?
    @State private var renameText = ""
    @State private var recentPlaces: [RecentPlace] = RecentPlaceStore.load()

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var manualCities: [SavedCity] {
        store.cities.filter { !$0.isCurrent }
    }

    private var currentCity: SavedCity? {
        store.cities.first(where: { $0.isCurrent })
    }

    var body: some View {
        NavigationStack {
            List {
                if trimmedQuery.isEmpty {
                    savedSections
                } else {
                    searchSections
                }
            }
            .listStyle(.insetGrouped)
            .scrollDismissesKeyboard(.immediately)
            .tint(CYTheme.accent)
            .navigationTitle("切换地址")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(
                text: $query,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "搜索城市或地址"
            )
            .onChange(of: query) { _, newValue in
                let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    editMode = .inactive
                }
                scheduleSearch(newValue)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.body.weight(.semibold))
                    }
                    .accessibilityLabel("返回")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if trimmedQuery.isEmpty {
                        Button(editMode == .active ? "完成" : "编辑") {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                editMode = editMode == .active ? .inactive : .active
                            }
                        }
                        .disabled(manualCities.isEmpty && editMode != .active)
                    }
                }
            }
            .environment(\.editMode, $editMode)
            .alert(
                "定位失败",
                isPresented: Binding(
                    get: { locationError != nil },
                    set: { newValue in
                        if !newValue { locationError = nil }
                    }
                )
            ) {
                if locationDenied {
                    Button("去设置") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            openURL(url)
                        }
                        locationError = nil
                    }
                }
                Button("好", role: .cancel) { locationError = nil }
            } message: {
                Text(locationError ?? "")
            }
            .onDisappear {
                searchTask?.cancel()
            }
        }
        .alert(
            "重命名城市",
            isPresented: Binding(
                get: { renamingCity != nil },
                set: { newValue in
                    if !newValue { renamingCity = nil }
                }
            )
        ) {
            TextField("城市名称", text: $renameText)
            Button("取消", role: .cancel) { renamingCity = nil }
            Button("保存") {
                if let city = renamingCity {
                    store.renameCity(city, to: renameText)
                }
                renamingCity = nil
            }
        } message: {
            Text("仅修改显示名称，不影响已保存的位置坐标。")
        }
    }

    // MARK: - 已保存城市

    @ViewBuilder
    private var savedSections: some View {
        Section {
            Button {
                handleCurrentLocationTap()
            } label: {
                currentLocationRow
            }
            .buttonStyle(.plain)
            .disabled(locating)
        } footer: {
            if locating {
                Text("正在获取当前位置…")
            }
        }

        Section {
            ForEach(manualCities) { city in
                manualCityRow(city)
            }
            .onDelete { offsets in
                let ids = Set(offsets.compactMap { index in
                    index < manualCities.count ? manualCities[index].id : nil
                })
                store.deleteCities(ids)
            }
            .onMove { offsets, destination in
                store.moveCities(fromOffsets: offsets, toOffset: destination)
            }
        } header: {
            HStack {
                Text("我的城市")
                Spacer()
                if !manualCities.isEmpty {
                    Text("\(manualCities.count) 个")
                        .font(.caption)
                        .foregroundStyle(CYTheme.secondaryText)
                }
            }
        } footer: {
            Text(editMode == .active
                 ? "拖动右侧手柄排序，轻点左侧红色按钮删除；完成后点右上角「完成」。"
                 : "轻点城市切换；左滑可重命名或删除；点右上角「编辑」可拖动排序。")
        }

        if manualCities.isEmpty && editMode != .active {
            Section {
                Text("还没有保存的城市，使用上方搜索添加。")
                    .font(.footnote)
                    .foregroundStyle(CYTheme.secondaryText)
            }
        }

        if !recentPlaces.isEmpty && editMode != .active {
            Section {
                ForEach(recentPlaces) { place in
                    Button {
                        store.addCity(
                            name: place.name,
                            address: place.address,
                            latitude: place.latitude,
                            longitude: place.longitude
                        )
                        dismiss()
                    } label: {
                        recentPlaceRow(place)
                    }
                    .buttonStyle(.plain)
                }
            } header: {
                HStack {
                    Text("最近记录")
                    Spacer()
                    Button("清除记录") {
                        recentPlaces = []
                        RecentPlaceStore.save([])
                    }
                    .font(.caption)
                    .foregroundStyle(CYTheme.secondaryText)
                }
            } footer: {
                Text("这里保存你最近通过搜索添加过的地点，轻点即可再次添加并切换。")
            }
        }
    }

    private func recentPlaceRow(_ place: RecentPlace) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "clock.arrow.circlepath")
                .foregroundStyle(CYTheme.secondaryText)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(place.name)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                if let address = place.address, !address.isEmpty {
                    Text(address)
                        .font(.caption)
                        .foregroundStyle(CYTheme.secondaryText)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 4)
            Image(systemName: "plus.circle")
                .foregroundStyle(CYTheme.accent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("再次添加 \(place.name)")
    }

    private func recordRecent(name: String, address: String?, latitude: Double, longitude: Double) {
        let place = RecentPlace(name: name, address: address, latitude: latitude, longitude: longitude)
        recentPlaces.removeAll { $0.id == place.id }
        recentPlaces.insert(place, at: 0)
        if recentPlaces.count > 12 {
            recentPlaces = Array(recentPlaces.prefix(12))
        }
        RecentPlaceStore.save(recentPlaces)
    }

    private var currentLocationRow: some View {
        HStack(spacing: 12) {
            Image(systemName: "location.fill")
                .foregroundStyle(CYTheme.accent)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(currentCity?.name ?? "当前位置")
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                if let current = currentCity {
                    Text((current.address ?? "").isEmpty ? "当前位置 · 点按重新定位" : (current.address ?? ""))
                        .font(.caption)
                        .foregroundStyle(CYTheme.secondaryText)
                        .lineLimit(2)
                } else {
                    Text("点按获取当前位置与详细地址")
                        .font(.caption)
                        .foregroundStyle(CYTheme.secondaryText)
                }
            }
            Spacer(minLength: 4)
            if locating {
                ProgressView()
            } else if store.selectedCity?.isCurrent == true {
                Image(systemName: "checkmark")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(CYTheme.accent)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func manualCityRow(_ city: SavedCity) -> some View {
        if editMode == .active {
            cityRowContent(city)
        } else {
            Button {
                store.select(city)
                dismiss()
            } label: {
                cityRowContent(city)
            }
            .buttonStyle(.plain)
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                Button(role: .destructive) {
                    store.deleteCity(city)
                } label: {
                    Label("删除", systemImage: "trash")
                }
                .disabled(store.cities.count <= 1)

                Button {
                    beginRename(city)
                } label: {
                    Label("重命名", systemImage: "pencil")
                }
                .tint(CYTheme.accent)
            }
            .contextMenu {
                Button {
                    beginRename(city)
                } label: {
                    Label("重命名", systemImage: "pencil")
                }
                Button(role: .destructive) {
                    store.deleteCity(city)
                } label: {
                    Label("删除", systemImage: "trash")
                }
                .disabled(store.cities.count <= 1)
            }
        }
    }

    private func cityRowContent(_ city: SavedCity) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "building.2.fill")
                .foregroundStyle(CYTheme.accent)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(city.name)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                if let address = city.address?.trimmingCharacters(in: .whitespacesAndNewlines), !address.isEmpty {
                    Text(address)
                        .font(.caption)
                        .foregroundStyle(CYTheme.secondaryText)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 4)
            if store.selectedCityID == city.id {
                Image(systemName: "checkmark")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(CYTheme.accent)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(city.name + ((city.address ?? "").isEmpty ? "" : "，\(city.address ?? "")") + (store.selectedCityID == city.id ? "，当前选中" : ""))
    }

    // MARK: - 搜索结果

    @ViewBuilder
    private var searchSections: some View {
        if searching && suggestions.isEmpty {
            Section {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("正在搜索“\(trimmedQuery)”…")
                        .font(.subheadline)
                        .foregroundStyle(CYTheme.secondaryText)
                }
                .padding(.vertical, 8)
            }
        } else if suggestions.isEmpty && didSearch {
            Section {
                ContentUnavailableView {
                    Label("未找到结果", systemImage: "magnifyingglass")
                } description: {
                    Text("没有找到与“\(trimmedQuery)”匹配的城市或地点")
                } actions: {
                    Button("重新搜索") {
                        scheduleSearch(trimmedQuery, force: true)
                    }
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            }
        } else {
            let cities = suggestions.filter { $0.kind == .city }
            let places = suggestions.filter { $0.kind == .place }
            if !cities.isEmpty {
                Section("城市") {
                    ForEach(cities) { suggestion in
                        suggestionRow(suggestion)
                    }
                }
            }
            if !places.isEmpty {
                Section("地点") {
                    ForEach(places) { suggestion in
                        suggestionRow(suggestion)
                    }
                }
            }
            Section {
                Text("轻点结果即可添加并切换到该城市天气。")
                    .font(.caption2)
                    .foregroundStyle(CYTheme.tertiaryText)
            }
        }
    }

    private func suggestionRow(_ suggestion: CitySuggestion) -> some View {
        Button {
            recordRecent(
                name: suggestion.name,
                address: suggestion.subtitle,
                latitude: suggestion.latitude,
                longitude: suggestion.longitude
            )
            store.addCity(
                name: suggestion.name,
                address: suggestion.subtitle,
                latitude: suggestion.latitude,
                longitude: suggestion.longitude
            )
            query = ""
            suggestions = []
            dismiss()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: suggestion.kind == .city ? "building.2.fill" : "mappin.and.ellipse")
                    .foregroundStyle(CYTheme.accent)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(suggestion.name)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    if let subtitle = suggestion.subtitle, !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(CYTheme.secondaryText)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 4)
                Image(systemName: "plus.circle.fill")
                    .foregroundStyle(CYTheme.accent)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
            .accessibilityLabel("添加 \(suggestion.name)")
        }
        .buttonStyle(.plain)
    }

    // MARK: - 行为

    private func scheduleSearch(_ text: String, force: Bool = false) {
        searchTask?.cancel()
        let keyword = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else {
            suggestions = []
            searching = false
            didSearch = false
            return
        }
        suggestions = []
        searching = true
        didSearch = false
        searchTask = Task { @MainActor in
            if !force {
                try? await Task.sleep(nanoseconds: 300_000_000)
            }
            if Task.isCancelled { return }
            let results = await CityResolver.search(keyword)
            if Task.isCancelled { return }
            guard keyword == trimmedQuery else { return }
            suggestions = results
            searching = false
            didSearch = true
        }
    }

    private func handleCurrentLocationTap() {
        guard !locating else { return }
        // 已有当前位置且未选中时直接切换；已选中时重新定位刷新。
        if let current = currentCity, store.selectedCity?.isCurrent != true {
            store.select(current)
            dismiss()
            return
        }
        locating = true
        locationDenied = false
        Task { @MainActor in
            do {
                let location = try await locationService.requestLocation()
                let latitude = location.coordinate.latitude
                let longitude = location.coordinate.longitude
                let resolved = await CityResolver.reversePlace(latitude: latitude, longitude: longitude)
                await store.updateCurrentLocation(
                    latitude: latitude,
                    longitude: longitude,
                    name: resolved?.name,
                    address: resolved?.address
                )
                locating = false
                dismiss()
            } catch {
                locating = false
                if let locationError = error as? LocationError, case .denied = locationError {
                    locationDenied = true
                }
                self.locationError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }

    private func beginRename(_ city: SavedCity) {
        renameText = city.name
        renamingCity = city
    }
}