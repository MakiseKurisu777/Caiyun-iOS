import SwiftUI

@main
struct CaiyunApp: App {
    @StateObject private var store = WeatherStore()
    @StateObject private var locationService = LocationService()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
                .environmentObject(locationService)
        }
    }
}