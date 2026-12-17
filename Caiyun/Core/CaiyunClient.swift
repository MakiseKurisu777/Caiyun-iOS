import Foundation

/// 彩云天气 App 同源接口客户端。
/// - 主数据：`wrapper.cyapi.cn` v2.7（`realtime` + `weather`）
/// - 预警与地理：`starplucker.cyapi.cn` v3（`alert/location`、`geo/place_search`、`geo/reverse`）
/// 接口与静态 token 来源见 2026-12-17 逆向报告 api-report.md，仅个人自用低频访问。
actor CaiyunClient {
    static let shared = CaiyunClient()

    private let token = "Y2FpeXVuIGFuZHJpb2QgYXBp"
    private let userAgent = "weather/7.65.0 (samsung SM-G9980; android/13)"
    private let appVersion = "7.65.0"
    private let deviceID: String
    private let session: URLSession
    private let decoder = JSONDecoder()

    init() {
        let defaults = UserDefaults.standard
        let key = "caiyun.device.id.v1"
        if let stored = defaults.string(forKey: key), !stored.isEmpty {
            deviceID = stored
        } else {
            let generated = UUID().uuidString
            defaults.set(generated, forKey: key)
            deviceID = generated
        }

        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 25
        config.httpShouldSetCookies = false
        config.httpCookieAcceptPolicy = .never
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: config)
    }

    /// 获取指定坐标的完整天气数据（实况 + 分钟降水 + 120 小时 + 16 天 + 预警）。
    func fetchWeather(latitude: Double, longitude: Double) async throws -> CYEnvelope {
        let coord = "\(Self.coordinateString(longitude)),\(Self.coordinateString(latitude))"
        guard let weatherURL = URL(string: "https://wrapper.cyapi.cn/v2.7/\(token)/\(coord)/weather?granu=minutely,hourly,daily&alert=true&unit=metric:v2&dailysteps=16&hourlysteps=120&lang=zh_CN"),
              let realtimeURL = URL(string: "https://wrapper.cyapi.cn/v2.7/\(token)/\(coord)/realtime") else {
            throw CaiyunError.invalidResponse
        }

        async let weatherTask = getJSON(url: weatherURL)
        async let realtimeTask = getJSON(url: realtimeURL)
        let weatherData = try await weatherTask
        let realtimeData = try await realtimeTask

        let rawWeather: RawWeatherEnvelope = try decode(weatherData)
        guard rawWeather.status == "ok", let rawResult = rawWeather.result else {
            throw CaiyunError.server(rawWeather.error ?? rawWeather.msg ?? "综合天气响应异常")
        }
        let rawRealtime: RawRealtimeEnvelope = try decode(realtimeData)
        guard rawRealtime.status == "ok", let realtime = rawRealtime.result?.realtime else {
            throw CaiyunError.server(rawRealtime.error ?? rawRealtime.msg ?? "实况天气响应异常")
        }

        // v3 本地预警：失败不影响主体天气；为空时回退到综合天气里的旧版预警。
        let v3Alerts = await fetchLocalAlerts(latitude: latitude, longitude: longitude)
        let legacyAlerts: [CYAlertItem] = (rawResult.alert?.content ?? []).map { mapLegacyAlert($0) }
        var alerts = v3Alerts.isEmpty ? legacyAlerts : v3Alerts
        var seen = Set<String>()
        alerts = alerts.filter { seen.insert($0.id).inserted }
        if alerts.count > 4 { alerts = Array(alerts.prefix(4)) }

        let result = CYResult(
            realtime: realtime,
            minutely: rawResult.minutely,
            hourly: rawResult.hourly,
            daily: rawResult.daily,
            alerts: alerts.isEmpty ? nil : alerts,
            forecastKeypoint: rawResult.forecastKeypoint
        )
        return CYEnvelope(status: "ok", serverTime: nil, location: nil, result: result, error: nil)
    }

    // MARK: - v3 地理

    func searchPlaces(query: String) async throws -> [CYPlaceResult] {
        var components = URLComponents(string: "https://starplucker.cyapi.cn/v3/geo/place_search")
        components?.queryItems = [
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "lngWest", value: "73"),
            URLQueryItem(name: "latSouth", value: "3"),
            URLQueryItem(name: "lngEast", value: "136"),
            URLQueryItem(name: "latNorth", value: "54"),
            URLQueryItem(name: "token", value: token),
            URLQueryItem(name: "lang", value: "zh_CN"),
            URLQueryItem(name: "limit", value: "8")
        ]
        guard let url = components?.url else { throw CaiyunError.invalidResponse }
        let data = try await getJSON(url: url)
        let response: RawPlaceSearch = try decode(data)
        return Array((response.items ?? []).prefix(12))
    }

    func reversePlace(latitude: Double, longitude: Double) async throws -> CYReverseResult {
        var components = URLComponents(string: "https://starplucker.cyapi.cn/v3/geo/reverse")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: Self.coordinateString(latitude)),
            URLQueryItem(name: "longitude", value: Self.coordinateString(longitude))
        ]
        guard let url = components?.url else { throw CaiyunError.invalidResponse }
        let data = try await getJSON(url: url)
        return try decode(data)
    }

    // MARK: - 网络

    private func fetchLocalAlerts(latitude: Double, longitude: Double) async -> [CYAlertItem] {
        var components = URLComponents(string: "https://starplucker.cyapi.cn/v3/alert/location")
        components?.queryItems = [
            URLQueryItem(name: "latitude", value: Self.coordinateString(latitude)),
            URLQueryItem(name: "longitude", value: Self.coordinateString(longitude)),
            URLQueryItem(name: "alert_source", value: "all")
        ]
        guard let url = components?.url else { return [] }
        guard let data = try? await getJSON(url: url),
              let response: RawAlertLocation = try? decode(data) else { return [] }
        return (response.alerts ?? []).compactMap { mapV3Alert($0) }
    }

    private func getJSON(url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("weather", forHTTPHeaderField: "App-Name")
        request.setValue(appVersion, forHTTPHeaderField: "app-version")
        request.setValue(deviceID, forHTTPHeaderField: "Device-Id")
        request.setValue("zh-CN", forHTTPHeaderField: "Accept-Language")
        request.setValue(UUID().uuidString, forHTTPHeaderField: "X-Request-ID")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as CaiyunError {
            throw error
        } catch {
            throw CaiyunError.network(error.localizedDescription)
        }
        guard let http = response as? HTTPURLResponse else { throw CaiyunError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            let text = String(data: data, encoding: .utf8) ?? ""
            throw CaiyunError.server("HTTP \(http.statusCode) \(text.prefix(120))")
        }
        return data
    }

    private func decode<T: Decodable>(_ data: Data) throws -> T {
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw CaiyunError.decoding(error.localizedDescription)
        }
    }

    private static func coordinateString(_ value: Double) -> String {
        String(format: "%.4f", value)
    }

    // MARK: - 预警映射

    private func mapV3Alert(_ raw: RawV3Alert) -> CYAlertItem? {
        let entries = raw.data ?? []
        let entry = entries.first(where: { ($0.language_code ?? "").lowercased().hasPrefix("zh") }) ?? entries.first
        guard let entry else { return nil }
        let name = entry.name ?? ""
        let title = name.isEmpty ? (entry.title ?? "") : name
        guard !title.isEmpty || !(entry.text ?? "").isEmpty else { return nil }

        let id = raw.id?.value ?? "\(title)|\(raw.publish_time?.value ?? "")"
        var tintHex: String?
        if let color = raw.color, let r = color.red, let g = color.green, let b = color.blue {
            let red = max(0, min(255, Int(r.rounded())))
            let green = max(0, min(255, Int(g.rounded())))
            let blue = max(0, min(255, Int(b.rounded())))
            tintHex = String(format: "%02X%02X%02X", red, green, blue)
        }

        let levelText: String?
        switch (entry.level ?? "").lowercased() {
        case "blue": levelText = "蓝色"
        case "yellow": levelText = "黄色"
        case "orange": levelText = "橙色"
        case "red": levelText = "红色"
        case "": levelText = nil
        default: levelText = entry.level
        }

        return CYAlertItem(
            id: id.isEmpty ? UUID().uuidString : id,
            title: title,
            description: entry.text ?? "",
            source: "",
            level: levelText,
            location: "",
            tintHex: tintHex
        )
    }

    private func mapLegacyAlert(_ raw: RawLegacyAlert) -> CYAlertItem {
        let title = raw.title?.value ?? ""
        let id: String = {
            if let value = raw.alertId?.value, !value.isEmpty { return value }
            if let value = raw.id?.value, !value.isEmpty { return value }
            return "\(title)|\(raw.publishTime?.value ?? "")|\(raw.location?.value ?? "")"
        }()
        let parts = [raw.province?.value, raw.city?.value, raw.county?.value].compactMap { $0 }.filter { !$0.isEmpty }
        let location = parts.isEmpty ? (raw.location?.value ?? "") : parts.joined(separator: " ")
        let level = raw.level?.value
        return CYAlertItem(
            id: id,
            title: title,
            description: raw.description?.value ?? "",
            source: raw.source?.value ?? "",
            level: (level?.isEmpty ?? true) ? nil : level,
            location: location,
            tintHex: nil
        )
    }
}

// MARK: - 上游响应解码结构

private struct RawWeatherEnvelope: Decodable {
    let status: String?
    let error: String?
    let msg: String?
    let result: RawWeatherResult?
}

private struct RawWeatherResult: Decodable {
    let alert: RawLegacyAlertBox?
    let minutely: CYMinutely?
    let hourly: CYHourly?
    let daily: CYDaily?
    let forecastKeypoint: String?

    enum CodingKeys: String, CodingKey {
        case alert, minutely, hourly, daily
        case forecastKeypoint = "forecast_keypoint"
    }
}

private struct RawLegacyAlertBox: Decodable {
    let status: String?
    let content: [RawLegacyAlert]?
}

private struct RawLegacyAlert: Decodable {
    let id: FlexibleString?
    let alertId: FlexibleString?
    let title: FlexibleString?
    let type: FlexibleString?
    let level: FlexibleString?
    let status: FlexibleString?
    let description: FlexibleString?
    let source: FlexibleString?
    let location: FlexibleString?
    let publishTime: FlexibleString?
    let code: FlexibleString?
    let adcode: FlexibleString?
    let province: FlexibleString?
    let city: FlexibleString?
    let county: FlexibleString?

    enum CodingKeys: String, CodingKey {
        case id, title, type, level, status, description, source, location, code, adcode, province, city, county
        case alertId = "alertId"
        case publishTime = "publish_time"
    }
}

private struct RawRealtimeEnvelope: Decodable {
    let status: String?
    let error: String?
    let msg: String?
    let result: RawRealtimeResult?
}

private struct RawRealtimeResult: Decodable {
    let realtime: CYRealtime?
}

private struct RawAlertLocation: Decodable {
    let alerts: [RawV3Alert]?
}

private struct RawV3Alert: Decodable {
    let id: FlexibleString?
    let source: FlexibleString?
    let alertType: FlexibleString?
    let publishTime: FlexibleString?
    let status: FlexibleString?
    let color: RawV3AlertColor?
    let data: [RawV3AlertData]?

    enum CodingKeys: String, CodingKey {
        case id, source, status, color, data
        case alertType = "alert_type"
        case publishTime = "publish_time"
    }
}

private struct RawV3AlertColor: Decodable {
    let red: Double?
    let green: Double?
    let blue: Double?
}

private struct RawV3AlertData: Decodable {
    let language_code: String?
    let title: String?
    let text: String?
    let level: String?
    let name: String?
}

private struct RawPlaceSearch: Decodable {
    let items: [CYPlaceResult]?
}

enum CaiyunError: LocalizedError {
    case network(String)
    case invalidResponse
    case server(String)
    case decoding(String)

    var errorDescription: String? {
        switch self {
        case .network(let message): return "网络请求失败：\(message)"
        case .invalidResponse: return "服务响应异常"
        case .server(let message): return "彩云数据返回错误：\(message)"
        case .decoding(let message): return "数据解析失败：\(message)"
        }
    }
}