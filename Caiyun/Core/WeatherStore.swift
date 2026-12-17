import Foundation
import SwiftUI

struct SavedCity: Codable, Identifiable, Hashable {
    var id: UUID
    var name: String
    var address: String?
    var latitude: Double
    var longitude: Double
    var isCurrent: Bool

    init(id: UUID = UUID(), name: String, address: String? = nil, latitude: Double, longitude: Double, isCurrent: Bool) {
        self.id = id
        self.name = name
        self.address = address
        self.latitude = latitude
        self.longitude = longitude
        self.isCurrent = isCurrent
    }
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
    private var refreshGeneration = 0
    private var didBootstrap = false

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
        guard !didBootstrap else { return }
        didBootstrap = true
        loadCacheForSelected()
        await refresh()
    }

    /// 每次刷新分配一个代号，切城市或重新刷新后旧请求的结果会被丢弃，避免串城市/旧数据覆盖新数据。
    func refresh() async {
        guard let city = selectedCity else { return }
        refreshGeneration += 1
        let generation = refreshGeneration
        isLoading = true
        errorMessage = nil

        do {
            let envelope = try await client.fetchWeather(latitude: city.latitude, longitude: city.longitude)
            guard generation == refreshGeneration, selectedCity?.id == city.id else { return }
            self.envelope = envelope
            lastUpdated = Date()
            saveCache(envelope, for: city)
            if (city.address ?? "").isEmpty {
                Task { [weak self] in
                    guard let self else { return }
                    if let resolved = await CityResolver.reversePlace(latitude: city.latitude, longitude: city.longitude) {
                        let detail: String
                        if let address = resolved.address, !address.isEmpty {
                            detail = address
                        } else {
                            detail = resolved.name
                        }
                        self.applyResolvedAddress(detail, for: city.id)
                    }
                }
            }
        } catch {
            guard generation == refreshGeneration, selectedCity?.id == city.id else { return }
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            if envelope == nil {
                loadCacheForSelected()
            }
        }
        if generation == refreshGeneration {
            isLoading = false
        }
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

    func addCity(name: String, address: String? = nil, latitude: Double, longitude: Double) {
        if let existing = cities.first(where: {
            !$0.isCurrent && abs($0.latitude - latitude) < 0.02 && abs($0.longitude - longitude) < 0.02
        }) {
            if let address, !address.isEmpty, let index = cities.firstIndex(where: { $0.id == existing.id }),
               (cities[index].address ?? "").isEmpty {
                cities[index].address = address
                persistCities()
            }
            select(existing)
            return
        }
        let city = SavedCity(name: name, address: address, latitude: latitude, longitude: longitude, isCurrent: false)
        cities.append(city)
        select(city)
    }

    private func applyResolvedAddress(_ address: String, for id: UUID) {
        guard !address.isEmpty, let index = cities.firstIndex(where: { $0.id == id }),
              (cities[index].address ?? "").isEmpty else { return }
        cities[index].address = address
        persistCities()
    }

    func deleteCity(_ city: SavedCity) {
        deleteCities([city.id])
    }

    func deleteCities(_ ids: Set<UUID>) {
        let deletable = cities.filter { ids.contains($0.id) && !$0.isCurrent }
        guard !deletable.isEmpty else { return }
        let remaining = cities.filter { city in !deletable.contains(where: { $0.id == city.id }) }
        guard !remaining.isEmpty else { return }
        cities = remaining
        if let selected = selectedCityID, !remaining.contains(where: { $0.id == selected }) {
            select(remaining[0])
        } else {
            persistCities()
        }
    }

    /// 仅调整手动城市的顺序，当前位置始终固定在最前。
    func moveCities(fromOffsets: IndexSet, toOffset: Int) {
        var manual = cities.filter { !$0.isCurrent }
        manual.move(fromOffsets: fromOffsets, toOffset: toOffset)
        let current = cities.filter { $0.isCurrent }
        cities = current + manual
        persistCities()
    }

    func renameCity(_ city: SavedCity, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = cities.firstIndex(where: { $0.id == city.id }) else { return }
        cities[index].name = trimmed
        persistCities()
    }

    func updateCurrentLocation(latitude: Double, longitude: Double, name: String?, address: String? = nil) async {
        let resolvedName = name ?? "当前位置"
        if let index = cities.firstIndex(where: { $0.isCurrent }) {
            let old = cities[index]
            cities[index].latitude = latitude
            cities[index].longitude = longitude
            cities[index].name = resolvedName
            cities[index].address = address
            // 位置变了，旧缓存不再可信，删除避免闪现上一次位置的天气。
            if abs(old.latitude - latitude) > 0.01 || abs(old.longitude - longitude) > 0.01 {
                try? FileManager.default.removeItem(at: cacheURL(for: old))
            }
        } else {
            let current = SavedCity(name: resolvedName, address: address, latitude: latitude, longitude: longitude, isCurrent: true)
            cities.insert(current, at: 0)
        }
        persistCities()
        if let current = cities.first(where: { $0.isCurrent }) {
            selectedCityID = current.id
            persistCities()
            envelope = nil
            lastUpdated = nil
            errorMessage = nil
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

    private func saveCache(_ envelope: CYEnvelope, for city: SavedCity) {
        guard let data = try? JSONEncoder().encode(envelope) else { return }
        try? data.write(to: cacheURL(for: city), options: .atomic)
    }

    private func loadCacheForSelected() {
        guard let city = selectedCity else { return }
        let url = cacheURL(for: city)
        if let data = try? Data(contentsOf: url),
           let cached = try? JSONDecoder().decode(CYEnvelope.self, from: data),
           cached.result != nil {
            envelope = cached
            let attrs = try? FileManager.default.attributesOfItem(atPath: url.path)
            lastUpdated = attrs?[.modificationDate] as? Date
        } else {
            envelope = nil
            lastUpdated = nil
        }
    }
}