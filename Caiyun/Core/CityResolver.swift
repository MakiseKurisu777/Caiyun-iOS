import Foundation
import CoreLocation
import MapKit

struct CitySuggestion: Identifiable, Hashable {
    enum Kind: Hashable {
        case city
        case place
    }

    let id = UUID()
    let name: String
    let subtitle: String?
    let latitude: Double
    let longitude: Double
    var kind: Kind = .place
}

struct BuiltinCity {
    let name: String
    let latitude: Double
    let longitude: Double
}

enum CityCatalog {
    /// 无网络/地理编码不可用时的兜底城市列表（GCJ-02 坐标，与彩云接口一致）。
    static let builtin: [BuiltinCity] = [
        BuiltinCity(name: "北京", latitude: 39.9042, longitude: 116.4074),
        BuiltinCity(name: "上海", latitude: 31.2304, longitude: 121.4737),
        BuiltinCity(name: "广州", latitude: 23.1291, longitude: 113.2644),
        BuiltinCity(name: "深圳", latitude: 22.5431, longitude: 114.0579),
        BuiltinCity(name: "杭州", latitude: 30.2741, longitude: 120.1551),
        BuiltinCity(name: "西安", latitude: 34.3416, longitude: 108.9398),
        BuiltinCity(name: "成都", latitude: 30.5728, longitude: 104.0668),
        BuiltinCity(name: "重庆", latitude: 29.5630, longitude: 106.5516),
        BuiltinCity(name: "武汉", latitude: 30.5928, longitude: 114.3055),
        BuiltinCity(name: "南京", latitude: 32.0603, longitude: 118.7969),
        BuiltinCity(name: "天津", latitude: 39.3434, longitude: 117.3616),
        BuiltinCity(name: "苏州", latitude: 31.2989, longitude: 120.5853),
        BuiltinCity(name: "郑州", latitude: 34.7466, longitude: 113.6254),
        BuiltinCity(name: "长沙", latitude: 28.2282, longitude: 112.9388),
        BuiltinCity(name: "青岛", latitude: 36.0671, longitude: 120.3826),
        BuiltinCity(name: "厦门", latitude: 24.4798, longitude: 118.0894),
        BuiltinCity(name: "昆明", latitude: 25.0389, longitude: 102.7183),
        BuiltinCity(name: "沈阳", latitude: 41.8057, longitude: 123.4315),
        BuiltinCity(name: "哈尔滨", latitude: 45.8038, longitude: 126.5349),
        BuiltinCity(name: "乌鲁木齐", latitude: 43.8256, longitude: 87.6168),
        BuiltinCity(name: "拉萨", latitude: 29.6520, longitude: 91.1721),
        BuiltinCity(name: "海口", latitude: 20.0440, longitude: 110.1999),
        BuiltinCity(name: "兰州", latitude: 36.0611, longitude: 103.8343),
        BuiltinCity(name: "贵阳", latitude: 26.6470, longitude: 106.6302),
        BuiltinCity(name: "福州", latitude: 26.0745, longitude: 119.2965),
        BuiltinCity(name: "南宁", latitude: 22.8170, longitude: 108.3665),
        BuiltinCity(name: "合肥", latitude: 31.8206, longitude: 117.2272),
        BuiltinCity(name: "石家庄", latitude: 38.0428, longitude: 114.5149),
        BuiltinCity(name: "太原", latitude: 37.8706, longitude: 112.5489),
        BuiltinCity(name: "南昌", latitude: 28.6820, longitude: 115.8579),
        BuiltinCity(name: "济南", latitude: 36.6512, longitude: 117.1201),
        BuiltinCity(name: "呼和浩特", latitude: 40.8424, longitude: 111.7490),
        BuiltinCity(name: "银川", latitude: 38.4872, longitude: 106.2309),
        BuiltinCity(name: "西宁", latitude: 36.6171, longitude: 101.7782),
        BuiltinCity(name: "长春", latitude: 43.8171, longitude: 125.3235),
        BuiltinCity(name: "大连", latitude: 38.9140, longitude: 121.6147)
    ]
}

enum CityResolver {
    struct ResolvedPlace {
        /// 用于标题的短地址，如“临潼区 陕鼓大道”。
        let name: String
        /// 完整地址，如“陕西省 西安市 临潼区 陕鼓大道”。
        let address: String?
    }

    /// 逆地理编码：优先 CoreLocation 获取街道/POI 级详细地址，失败时回退彩云 v3 逆地理。
    static func reversePlace(latitude: Double, longitude: Double) async -> ResolvedPlace? {
        let geocoder = CLGeocoder()
        let location = CLLocation(latitude: latitude, longitude: longitude)
        if let placemarks = try? await geocoder.reverseGeocodeLocation(location, preferredLocale: Locale(identifier: "zh_CN")),
           let placemark = placemarks.first {
            let province = clean(placemark.administrativeArea)
            let city = clean(placemark.locality) ?? province
            let district = clean(placemark.subLocality) ?? clean(placemark.subAdministrativeArea)
            let street = clean(placemark.thoroughfare)
            let poi = clean(placemark.name)

            var shortParts: [String] = []
            for part in [district, street] {
                if let part, !part.isEmpty, !shortParts.contains(part) { shortParts.append(part) }
            }
            if shortParts.isEmpty, let poi, !shortParts.contains(poi) { shortParts.append(poi) }
            if shortParts.isEmpty, let city, !shortParts.contains(city) { shortParts.append(city) }

            var fullParts: [String] = []
            for part in [province, city, district, street, poi] {
                if let part, !part.isEmpty, !fullParts.contains(part) { fullParts.append(part) }
            }

            let shortName = shortParts.joined(separator: " ")
            let fullAddress = fullParts.joined(separator: " ")
            if !shortName.isEmpty || !fullAddress.isEmpty {
                return ResolvedPlace(
                    name: shortName.isEmpty ? (fullAddress.isEmpty ? "当前位置" : fullAddress) : shortName,
                    address: fullAddress.isEmpty ? nil : fullAddress
                )
            }
        }

        if let result = try? await CaiyunClient.shared.reversePlace(latitude: latitude, longitude: longitude) {
            let address = clean(result.address)
            let name = clean(result.name)
            if let name, !name.isEmpty {
                return ResolvedPlace(name: name, address: address)
            }
            if let address, !address.isEmpty {
                return ResolvedPlace(name: address, address: address)
            }
        }
        return nil
    }

    private static func clean(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { return nil }
        return trimmed
    }

    /// 城市/地点搜索：热门城市 + 彩云 v3 地点搜索（结果缺少城市时回退 MapKit 补充），
/// 城市级结果优先展示，并按名称与坐标去重。
    static func search(_ query: String) async -> [CitySuggestion] {
        let keyword = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !keyword.isEmpty else { return [] }

        var results: [CitySuggestion] = []
        var seenKeys = Set<String>()

        func normalizedName(_ name: String) -> String {
            var text = name.trimmingCharacters(in: .whitespacesAndNewlines)
            for suffix in ["自治州", "地区", "市", "县"] where text.hasSuffix(suffix) && text.count > suffix.count {
                text.removeLast(suffix.count)
                break
            }
            return text
        }

        func append(_ item: CitySuggestion) {
            let key = "\(item.name)|\(Int((item.latitude * 100).rounded()))|\(Int((item.longitude * 100).rounded()))"
            guard seenKeys.insert(key).inserted else { return }
            let normalized = normalizedName(item.name)
            let duplicate = results.contains { existing in
                normalizedName(existing.name) == normalized
                    && abs(existing.latitude - item.latitude) < 0.3
                    && abs(existing.longitude - item.longitude) < 0.3
            }
            if duplicate { return }
            results.append(item)
        }

        for city in CityCatalog.builtin where city.name.contains(keyword) || keyword.contains(city.name) {
            append(CitySuggestion(name: city.name, subtitle: nil, latitude: city.latitude, longitude: city.longitude, kind: .city))
        }

        var hasCityResult = !results.isEmpty
        if let places = try? await CaiyunClient.shared.searchPlaces(query: keyword), !places.isEmpty {
            let trimmedKeyword = keyword.replacingOccurrences(of: "市", with: "")
            let sorted = places.enumerated().sorted { lhs, rhs in
                cityRank(name: lhs.element.name, keyword: trimmedKeyword) < cityRank(name: rhs.element.name, keyword: trimmedKeyword)
                    || (cityRank(name: lhs.element.name, keyword: trimmedKeyword) == cityRank(name: rhs.element.name, keyword: trimmedKeyword) && lhs.offset < rhs.offset)
            }
            for (_, place) in sorted {
                let address = place.address?.trimmingCharacters(in: .whitespacesAndNewlines)
                let subtitle = (address?.isEmpty ?? true) ? nil : address
                let isCity = isCityLike(place.name)
                if isCity { hasCityResult = true }
                append(CitySuggestion(
                    name: place.name,
                    subtitle: subtitle,
                    latitude: place.location.latitude,
                    longitude: place.location.longitude,
                    kind: isCity ? .city : .place
                ))
                if results.count >= 18 { break }
            }
        }

        // 彩云地点库以国内 POI 为主：没有城市级结果时（如搜索境外城市），再查 MapKit 补充。
        if !hasCityResult {
            let request = MKLocalSearch.Request()
            request.naturalLanguageQuery = keyword
            let response: MKLocalSearch.Response? = await withCheckedContinuation { continuation in
                MKLocalSearch(request: request).start { response, _ in
                    continuation.resume(returning: response)
                }
            }
            if let items = response?.mapItems {
                for item in items {
                    let placemark = item.placemark
                    let name = placemark.locality ?? placemark.administrativeArea ?? placemark.name ?? ""
                    guard !name.isEmpty else { continue }
                    let coordinate = placemark.coordinate
                    guard CLLocationCoordinate2DIsValid(coordinate) else { continue }
                    let subtitleParts = [placemark.administrativeArea, placemark.subLocality, placemark.name]
                        .compactMap { $0 }
                        .filter { !$0.isEmpty && $0 != name }
                    let subtitle = subtitleParts.isEmpty ? nil : subtitleParts.joined(separator: " · ")
                    let isCity = placemark.locality != nil
                    append(CitySuggestion(
                        name: name,
                        subtitle: subtitle,
                        latitude: coordinate.latitude,
                        longitude: coordinate.longitude,
                        kind: isCity ? .city : .place
                    ))
                    if results.count >= 18 { break }
                }
            }
        }
        return results.sorted { lhs, rhs in
            if lhs.kind != rhs.kind { return lhs.kind == .city && rhs.kind == .place }
            return false
        }
    }

    private static func isCityLike(_ name: String) -> Bool {
        ["市", "自治州", "地区", "盟"].contains { name.hasSuffix($0) }
    }

    private static func cityRank(name: String, keyword: String) -> Int {
        let normalized = name.replacingOccurrences(of: "市", with: "")
        if normalized == keyword || name == keyword { return 0 }
        if normalized.hasPrefix(keyword) && isCityLike(name) { return 1 }
        if normalized.hasPrefix(keyword) { return 2 }
        if name.contains(keyword) { return 3 }
        return 4
    }
}