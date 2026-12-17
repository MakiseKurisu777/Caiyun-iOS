import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject private var store: WeatherStore
    @EnvironmentObject private var locationService: LocationService
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.colorScheme) private var colorScheme
    @State private var showCities = false
    @State private var showSettings = false

    /// iPad 横竖屏 regular 宽度下用双栏卡片布局；iPhone 保持单列。
    private var usesTwoColumns: Bool {
        horizontalSizeClass == .regular && UIDevice.current.userInterfaceIdiom == .pad
    }

    private var backdropTint: Color {
        if let skycon = store.envelope?.result?.realtime?.skycon {
            return SkyconStyle.tint(skycon)
        }
        return CYTheme.accent
    }

    private var pageBackdrop: some View {
        ZStack {
            CYTheme.pageBackground
            LinearGradient(
                colors: [
                    backdropTint.opacity(colorScheme == .dark ? 0.18 : 0.15),
                    CYTheme.pageBackground.opacity(0)
                ],
                startPoint: .top,
                endPoint: UnitPoint(x: 0.5, y: 0.42)
            )
        }
        .ignoresSafeArea()
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { _ in
                ScrollView {
                    if let envelope = store.envelope, let result = envelope.result {
                        content(result: result)
                    } else if store.isLoading {
                        LoadingPlaceholder()
                    } else {
                        ErrorStateView(message: store.errorMessage ?? "暂无天气数据") {
                            Task { await store.refresh() }
                        }
                    }
                }
                .background { pageBackdrop }
                .refreshable {
                    await store.refresh()
                }
                .navigationTitle("")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        // 轻点进入城市管理；长按弹出已保存城市，快速切换。
                        QuickCityMenu(
                            cities: store.cities,
                            selectedID: store.selectedCityID,
                            onSelect: { store.select($0) },
                            onManage: { showCities = true }
                        )
                        .accessibilityLabel("城市管理")
                        .accessibilityHint("轻点打开城市管理，长按快速切换已保存的城市")
                    }
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        Button {
                            refreshWithHaptic()
                        } label: {
                            if store.isLoading {
                                ProgressView()
                                    .controlSize(.small)
                            } else {
                                Image(systemName: "arrow.clockwise")
                            }
                        }
                        .disabled(store.isLoading)
                        .accessibilityLabel("刷新天气")

                        Button {
                            showSettings = true
                        } label: {
                            Image(systemName: "gearshape")
                        }
                        .accessibilityLabel("设置")
                    }
                }
                .fullScreenCover(isPresented: $showCities) {
                    CityListView()
                        .environmentObject(store)
                        .environmentObject(locationService)
                        .environmentObject(settings)
                }
                .task {
                    await store.bootstrap()
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(settings)
                .presentationDragIndicator(.visible)
        }
    }

    @ViewBuilder
    private func content(result: CYResult) -> some View {
        if usesTwoColumns {
            let visible = settings.visibleSections
            let leftSections = Array(visible.prefix(2))
            let rightSections = Array(visible.dropFirst(2))
            HStack(alignment: .top, spacing: 14) {
                VStack(spacing: 14) {
                    HeaderBlock(city: store.selectedCity, result: result)
                        .id("top")
                    statusBlocks(result: result)
                    ForEach(leftSections) { section in
                        sectionView(section, result: result)
                    }
                }
                VStack(spacing: 14) {
                    ForEach(rightSections) { section in
                        sectionView(section, result: result)
                    }
                    FooterBlock(updated: store.lastUpdated)
                        .id("bottom")
                }
            }
            .frame(maxWidth: 1180)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
        } else {
            VStack(spacing: 14) {
                HeaderBlock(city: store.selectedCity, result: result)
                    .id("top")
                statusBlocks(result: result)
                ForEach(settings.visibleSections) { section in
                    sectionView(section, result: result)
                }
                FooterBlock(updated: store.lastUpdated)
                    .id("bottom")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
    }

    @ViewBuilder
    private func sectionView(_ section: HomeSection, result: CYResult) -> some View {
        switch section {
        case .minutely:
            MinutelyCard(minutely: result.minutely, keypoint: result.forecastKeypoint, cityName: store.selectedCity?.name)
                .id(section.rawValue)
        case .hourly:
            HourlyCard(hourly: result.hourly, cityName: store.selectedCity?.name)
                .id(section.rawValue)
        case .trend:
            DailyTrendCard(daily: result.daily)
                .id(section.rawValue)
        case .daily:
            DailyCard(daily: result.daily, cityName: store.selectedCity?.name, currentTemperature: result.realtime?.temperature)
                .id(section.rawValue)
        case .sun:
            SunCard(daily: result.daily, cityName: store.selectedCity?.name)
                .id(section.rawValue)
        case .aqi:
            AirQualityCard(air: result.realtime?.airQuality, hourly: result.hourly?.airQuality, cityName: store.selectedCity?.name)
                .id(section.rawValue)
        case .life:
            LifeIndexCard(daily: result.daily, realtime: result.realtime)
                .id(section.rawValue)
        }
    }

    @ViewBuilder
    private func statusBlocks(result: CYResult) -> some View {
        if let error = store.errorMessage {
            ErrorBanner(message: error) {
                Task { await store.refresh() }
            }
        }
        if let alerts = result.alerts, !alerts.isEmpty {
            AlertsCard(items: alerts)
        }
    }

    private func refreshWithHaptic() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        Task { await store.refresh() }
    }
}

/// 左上角城市入口：轻点打开城市管理，长按弹出已保存城市快速切换。
private struct QuickCityMenu: View {
    let cities: [SavedCity]
    let selectedID: UUID?
    let onSelect: (SavedCity) -> Void
    let onManage: () -> Void

    var body: some View {
        Menu {
            Section("快速切换城市") {
                ForEach(cities) { city in
                    Button {
                        onSelect(city)
                    } label: {
                        cityLabel(city)
                    }
                }
            }
            Button(action: onManage) {
                Label("管理城市…", systemImage: "slider.horizontal.3")
            }
        } label: {
            Image(systemName: "list.bullet")
        } primaryAction: {
            onManage()
        }
    }

    private func cityLabel(_ city: SavedCity) -> some View {
        let isSelected = city.id == selectedID
        return Label(city.name, systemImage: isSelected ? "checkmark" : "")
    }
}