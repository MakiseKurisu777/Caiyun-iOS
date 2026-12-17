import SwiftUI

struct CityListView: View {
    @EnvironmentObject private var store: WeatherStore
    @EnvironmentObject private var locationService: LocationService
    @Environment(\.dismiss) private var dismiss
    @State private var showSearch = false
    @State private var locating = false
    @State private var locationError: String?

    private var manualCities: [SavedCity] {
        store.cities.filter { !$0.isCurrent }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        useCurrentLocation()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "location.fill")
                                .foregroundStyle(CYTheme.accent)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("当前位置")
                                    .foregroundStyle(.primary)
                                if let current = store.cities.first(where: { $0.isCurrent }) {
                                    Text(current.name)
                                        .font(.caption)
                                        .foregroundStyle(CYTheme.secondaryText)
                                }
                            }
                            Spacer()
                            if locating {
                                ProgressView()
                            } else if store.selectedCity?.isCurrent == true {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(CYTheme.accent)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(locating)
                }

                Section("我的城市") {
                    ForEach(manualCities) { city in
                        Button {
                            store.select(city)
                            dismiss()
                        } label: {
                            HStack {
                                Text(city.name)
                                    .foregroundStyle(.primary)
                                Spacer()
                                if store.selectedCityID == city.id {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(CYTheme.accent)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete { offsets in
                        for index in offsets where index < manualCities.count {
                            store.deleteCity(manualCities[index])
                        }
                    }
                }
            }
            .navigationTitle("城市")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("完成") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSearch = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("添加城市")
                }
            }
            .alert(
                "定位失败",
                isPresented: Binding(
                    get: { locationError != nil },
                    set: { newValue in
                        if !newValue { locationError = nil }
                    }
                )
            ) {
                Button("好", role: .cancel) {}
            } message: {
                Text(locationError ?? "")
            }
            .sheet(isPresented: $showSearch) {
                CitySearchView()
                    .environmentObject(store)
            }
            .task {
                #if DEBUG
                if DebugLaunch.searchQuery != nil {
                    try? await Task.sleep(nanoseconds: 600_000_000)
                    showSearch = true
                }
                #endif
            }
        }
    }

    private func useCurrentLocation() {
        guard !locating else { return }
        locating = true
        Task { @MainActor in
            do {
                let location = try await locationService.requestLocation()
                let latitude = location.coordinate.latitude
                let longitude = location.coordinate.longitude
                let name = await CityResolver.reverseName(latitude: latitude, longitude: longitude)
                await store.updateCurrentLocation(latitude: latitude, longitude: longitude, name: name)
                locating = false
                dismiss()
            } catch {
                locating = false
                locationError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
        }
    }
}