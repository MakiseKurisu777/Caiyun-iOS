import SwiftUI
import UIKit

#if DEBUG
/// 仅 Debug 模拟器构建生效的启动参数，用于 GitHub Actions 自动截图检查 UI。
enum DebugLaunch {
    private static let args = ProcessInfo.processInfo.arguments

    static var section: String? {
        guard let index = args.firstIndex(of: "-ui-section"), index + 1 < args.count else { return nil }
        return args[index + 1]
    }

    static var autoCities: Bool {
        args.contains("-ui-open-cities")
    }

    static var searchQuery: String? {
        guard let index = args.firstIndex(of: "-ui-search-query"), index + 1 < args.count else { return nil }
        return args[index + 1]
    }
}
#endif

struct HomeView: View {
    @EnvironmentObject private var store: WeatherStore
    @EnvironmentObject private var locationService: LocationService
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var showCities = false

    /// iPad 横竖屏 regular 宽度下用双栏卡片布局；iPhone 保持单列。
    private var usesTwoColumns: Bool {
        horizontalSizeClass == .regular && UIDevice.current.userInterfaceIdiom == .pad
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    if let envelope = store.envelope, let result = envelope.result {
                        if usesTwoColumns {
                            HStack(alignment: .top, spacing: 14) {
                                VStack(spacing: 14) {
                                    HeaderBlock(city: store.selectedCity, result: result)
                                        .id("top")
                                    statusBlocks(result: result)
                                    MinutelyCard(minutely: result.minutely, keypoint: result.forecastKeypoint)
                                        .id("minutely")
                                    HourlyCard(hourly: result.hourly)
                                        .id("hourly")
                                }
                                VStack(spacing: 14) {
                                    DailyCard(daily: result.daily)
                                        .id("daily")
                                    AirQualityCard(air: result.realtime?.airQuality)
                                        .id("aqi")
                                    LifeIndexCard(daily: result.daily, realtime: result.realtime)
                                        .id("life")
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
                                MinutelyCard(minutely: result.minutely, keypoint: result.forecastKeypoint)
                                    .id("minutely")
                                HourlyCard(hourly: result.hourly)
                                    .id("hourly")
                                DailyCard(daily: result.daily)
                                    .id("daily")
                                AirQualityCard(air: result.realtime?.airQuality)
                                    .id("aqi")
                                LifeIndexCard(daily: result.daily, realtime: result.realtime)
                                    .id("life")
                                FooterBlock(updated: store.lastUpdated)
                                    .id("bottom")
                                #if DEBUG
                                if DebugLaunch.section != nil {
                                    Color.clear.frame(height: 600)
                                }
                                #endif
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                        }
                    } else if store.isLoading {
                        LoadingPlaceholder()
                    } else {
                        ErrorStateView(message: store.errorMessage ?? "暂无天气数据") {
                            Task { await store.refresh() }
                        }
                    }
                }
                .background(CYTheme.pageBackground.ignoresSafeArea())
                .refreshable {
                    await store.refresh()
                }
                .navigationTitle("")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            showCities = true
                        } label: {
                            Image(systemName: "list.bullet")
                        }
                        .accessibilityLabel("城市管理")
                    }
                    ToolbarItem(placement: .topBarTrailing) {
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
                    }
                }
                .sheet(isPresented: $showCities) {
                    CityListView()
                        .environmentObject(store)
                        .environmentObject(locationService)
                }
                .task {
                    await store.bootstrap()
                    #if DEBUG
                    if DebugLaunch.autoCities {
                        try? await Task.sleep(nanoseconds: 400_000_000)
                        showCities = true
                    }
                    if let section = DebugLaunch.section {
                        try? await Task.sleep(nanoseconds: 500_000_000)
                        withAnimation(nil) {
                            proxy.scrollTo(section, anchor: .top)
                        }
                    }
                    #endif
                }
            }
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