import Foundation
import SwiftUI

struct SavedCity: Codable, Identifiable, Hashable {
    var id: UUID
    var name: String
    var latitude: Double
    var longitude: Double
    var isCurrent: Bool
}

@MainActor
final class WeatherStore: ObservableObject {
    @Published private(set) var cities: [SavedCity]
    @Published var selectedCityID: UUID?
    @Published private(set) var envelope: CYEnvelope?
    @Published private(set) var isLoading = false
    @Published private(set) var lastUpdated: Date?
    @Published var errorMessage: String?

    private let defaults = UserDefaults.standard
    private let citiesKey = "caiyun.cities.v1"
    private let selectedKey = "caiyun.selected.v1"
    private let cacheDirectory: URL
    private let client = CaiyunClient.shared

    var selectedCity: SavedCity? {
        if let id = selectedCityID, let hit = cities.first(where: { $0.id == id }) {
            return hit
        }
        return cities.first
    }

    init() {
        let decoder = JSONDecoder()
        let storedCities: [SavedCity]
        if let data = UserDefaults.standard.data(forKey: "caiyun.cities.v1"),
           let list = try? decoder.decode([SavedCity].self, from: data),
           !list.isEmpty {
            storedCities = list
        } else {
            storedCities = [
                SavedCity(id: UUID(), name: "西安", latitude: 34.3416, longitude: 108.9398, isCurrent: false)
            ]
        }
        cities = storedCities

        if let raw = UserDefaults.standard.string(forKey: "caiyun.selected.v1"),
           let id = UUID(uuidString: raw),
           storedCities.contains(where: { $0.id == id }) {
            selectedCityID = id
        } else {
            selectedCityID = storedCities.first?.id
        }

        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        cacheDirectory = base.appendingPathComponent("CaiyunWeatherCache", isDirectory: true)
        try? FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }

    func bootstrap() async {
        loadCacheForSelected()
        await refresh()
    }

    func refresh() async {
        guard let city = selectedCity else { return }
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        do {
            let payload = try await client.fetchWeather(latitude: city.latitude, longitude: city.longitude)
            envelope = payload.envelope
            lastUpdated = Date()
            try? payload.raw.write(to: cacheURL(for: city), options: .atomic)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            if envelope == nil {
                loadCacheForSelected()
            }
        }
        isLoading = false
    }

    func select(_ city: SavedCity) {
        selectedCityID = city.id
        persistCities()
        envelope = nil
        lastUpdated = nil
        errorMessage = nil
        loadCacheForSelected()
        Task { await refresh() }
    }

    func addCity(name: String, latitude: Double, longitude: Double) {
        if let existing = cities.first(where: {
            !$0.isCurrent && abs($0.latitude - latitude) < 0.02 && abs($0.longitude - longitude) < 0.02
        }) {
            select(existing)
            return
        }
        let city = SavedCity(id: UUID(), name: name, latitude: latitude, longitude: longitude, isCurrent: false)
        cities.append(city)
        select(city)
    }

    func deleteCity(_ city: SavedCity) {
        guard !city.isCurrent, cities.count > 1 else { return }
        cities.removeAll { $0.id == city.id }
        if selectedCityID == city.id {
            selectedCityID = cities.first?.id
            persistCities()
            envelope = nil
            loadCacheForSelected()
            Task { await refresh() }
        } else {
            persistCities()
        }
    }

    func updateCurrentLocation(latitude: Double, longitude: Double, name: String?) async {
        let resolvedName = name ?? "当前位置"
        if let index = cities.firstIndex(where: { $0.isCurrent }) {
            cities[index].latitude = latitude
            cities[index].longitude = longitude
            cities[index].name = resolvedName
        } else {
            let current = SavedCity(id: UUID(), name: resolvedName, latitude: latitude, longitude: longitude, isCurrent: true)
            cities.insert(current, at: 0)
        }
        persistCities()
        if let current = cities.first(where: { $0.isCurrent }) {
            selectedCityID = current.id
            persistCities()
            envelope = nil
            lastUpdated = nil
            errorMessage = nil
            loadCacheForSelected()
            await refresh()
        }
    }

    private func persistCities() {
        if let data = try? JSONEncoder().encode(cities) {
            defaults.set(data, forKey: citiesKey)
        }
        defaults.set(selectedCityID?.uuidString, forKey: selectedKey)
    }

    private func cacheURL(for city: SavedCity) -> URL {
        cacheDirectory.appendingPathComponent("weather-\(city.id.uuidString).json")
    }

    private func loadCacheForSelected() {
        guard let city = selectedCity else { return }
        let url = cacheURL(for: city)
        if let data = try? Data(contentsOf: url),
           let cached = try? JSONDecoder().decode(CYEnvelope.self, from: data) {
            envelope = cached
            let attrs = try? FileManager.default.attributesOfItem(atPath: url.path)
            lastUpdated = attrs?[.modificationDate] as? Date
        } else {
            envelope = nil
            lastUpdated = nil
        }
    }
}