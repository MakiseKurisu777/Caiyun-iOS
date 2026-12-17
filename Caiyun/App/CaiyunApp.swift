import SwiftUI

@main
struct CaiyunApp: App {
    @StateObject private var store = WeatherStore()
    @StateObject private var locationService = LocationService()
    @StateObject private var settings = AppSettings()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
                .environmentObject(locationService)
                .environmentObject(settings)
                .preferredColorScheme(settings.appearance.colorScheme)
                .tint(CYTheme.accent)
        }
    }
}