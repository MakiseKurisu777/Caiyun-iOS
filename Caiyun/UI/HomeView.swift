import SwiftUI
import UIKit

struct HomeView: View {
    @EnvironmentObject private var store: WeatherStore
    @EnvironmentObject private var locationService: LocationService
    @State private var showCities = false

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 14) {
                    if let envelope = store.envelope, let result = envelope.result {
                        HeaderBlock(city: store.selectedCity, envelope: envelope, result: result)

                        if let error = store.errorMessage {
                            ErrorBanner(message: error) {
                                Task { await store.refresh() }
                            }
                        }

                        if let alerts = result.alert?.content, !alerts.isEmpty {
                            AlertsCard(items: alerts)
                        }

                        MinutelyCard(minutely: result.minutely, keypoint: result.forecastKeypoint)
                        HourlyCard(hourly: result.hourly)
                        DailyCard(daily: result.daily)
                        AirQualityCard(air: result.realtime?.airQuality)
                        LifeIndexCard(daily: result.daily, realtime: result.realtime)
                        FooterBlock(updated: store.lastUpdated)
                    } else if store.isLoading {
                        LoadingPlaceholder()
                    } else {
                        ErrorStateView(message: store.errorMessage ?? "暂无天气数据") {
                            Task { await store.refresh() }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
            .background(CYTheme.pageBackground.ignoresSafeArea())
            .refreshable {
                await store.refresh()
            }
            .navigationTitle(store.selectedCity?.name ?? "彩云")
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
            }
        }
    }

    private func refreshWithHaptic() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        Task { await store.refresh() }
    }
}