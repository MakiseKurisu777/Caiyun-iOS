import Foundation

// 彩云天气 App 同源接口数据模型。
// 数据来自 wrapper.cyapi.cn v2.7（实况 / 综合天气）与 starplucker.cyapi.cn v3（预警 / 地理），
// 字段结构参考 2026-12-17 逆向报告 api-report.md 与实测样本。
// 所有模型均为 Codable，合并后的 CYEnvelope 直接落盘做本地缓存。

/// 服务端同一字段在不同接口里可能是数字或字符串，统一转成字符串。
struct FlexibleString: Codable, Hashable {
    let value: String

    init(_ raw: String) { value = raw }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let s = try? container.decode(String.self) {
            value = s
        } else if let i = try? container.decode(Int.self) {
            value = String(i)
        } else if let d = try? container.decode(Double.self) {
            if d == d.rounded() { value = String(Int(d)) } else { value = String(d) }
        } else if let b = try? container.decode(Bool.self) {
            value = b ? "1" : "0"
        } else {
            value = ""
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }
}

// MARK: - 顶层

struct CYEnvelope: Codable {
    let status: String?
    let serverTime: Double?
    let location: [Double]?
    let result: CYResult?
    let error: String?

    enum CodingKeys: String, CodingKey {
        case status, result, error, location
        case serverTime = "server_time"
    }
}

struct CYResult: Codable {
    let realtime: CYRealtime?
    let minutely: CYMinutely?
    let hourly: CYHourly?
    let daily: CYDaily?
    let alerts: [CYAlertItem]?
    let forecastKeypoint: String?

    enum CodingKeys: String, CodingKey {
        case realtime, minutely, hourly, daily, alerts
        case forecastKeypoint = "forecast_keypoint"
    }
}

// MARK: - 通用小结构

struct CYWind: Codable, Hashable {
    let speed: Double?
    let direction: Double?
}

struct CYAQIValue: Codable, Hashable {
    let chn: Double?
    let usa: Double?

    enum CodingKeys: String, CodingKey { case chn, usa }

    init(from decoder: Decoder) throws {
        if let container = try? decoder.container(keyedBy: CodingKeys.self) {
            chn = try? container.decodeIfPresent(Double.self, forKey: .chn)
            usa = try? container.decodeIfPresent(Double.self, forKey: .usa)
        } else {
            let single = try decoder.singleValueContainer()
            chn = try? single.decode(Double.self)
            usa = nil
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(chn, forKey: .chn)
        try container.encodeIfPresent(usa, forKey: .usa)
    }
}

struct CYAQIDescription: Codable {
    let chn: String?
    let usa: String?
}

struct CYLifeIndexItem: Codable, Hashable {
    let date: String?
    let index: FlexibleString?
    let desc: String?
}

// MARK: - 实况

struct CYLocalPrecipitation: Codable {
    let status: String?
    let datasource: String?
    let intensity: Double?
}

struct CYNearestPrecipitation: Codable {
    let status: String?
    let distance: Double?
    let intensity: Double?
}

struct CYPrecipitation: Codable {
    let local: CYLocalPrecipitation?
    let nearest: CYNearestPrecipitation?
}

struct CYAirQuality: Codable {
    let pm25: Double?
    let pm10: Double?
    let o3: Double?
    let so2: Double?
    let no2: Double?
    let co: Double?
    let aqi: CYAQIValue?
    let description: CYAQIDescription?
    let obsTime: Double?

    enum CodingKeys: String, CodingKey {
        case pm25, pm10, o3, so2, no2, co, aqi, description
        case obsTime = "obs_time"
    }
}

struct CYRealtimeLifeIndex: Codable {
    let ultraviolet: CYLifeIndexItem?
    let comfort: CYLifeIndexItem?
}

struct CYRealtime: Codable {
    let status: String?
    let temperature: Double?
    let humidity: Double?
    let cloudrate: Double?
    let skycon: String?
    let visibility: Double?
    let dswrf: Double?
    let wind: CYWind?
    let pressure: Double?
    let apparentTemperature: Double?
    let precipitation: CYPrecipitation?
    let airQuality: CYAirQuality?
    let lifeIndex: CYRealtimeLifeIndex?

    enum CodingKeys: String, CodingKey {
        case status, temperature, humidity, cloudrate, skycon, visibility, dswrf, wind, pressure, precipitation
        case apparentTemperature = "apparent_temperature"
        case airQuality = "air_quality"
        case lifeIndex = "life_index"
    }
}

// MARK: - 分钟级降水

struct CYMinutely: Codable {
    let status: String?
    let datasource: String?
    let description: String?
    let precipitation2H: [Double]?
    let precipitation: [Double]?
    let accumulation: [Double]?
    let probability: [Double]?

    enum CodingKeys: String, CodingKey {
        case status, datasource, description, precipitation, accumulation, probability
        case precipitation2H = "precipitation_2h"
    }
}

// MARK: - 逐小时

struct CYHourlyValue: Codable {
    let datetime: String
    let value: Double
    /// 降水量数组里附带的降水概率（0-100）。
    let probability: Double?
}

struct CYHourlySkycon: Codable {
    let datetime: String
    let value: String
}

struct CYHourlyWind: Codable {
    let datetime: String
    let speed: Double?
    let direction: Double?
}

struct CYHourlyAQI: Codable {
    let datetime: String
    let value: CYAQIValue
}

struct CYHourlyAirQuality: Codable {
    let aqi: [CYHourlyAQI]?
    let pm25: [CYHourlyValue]?
}

struct CYHourly: Codable {
    let status: String?
    let description: String?
    let precipitation: [CYHourlyValue]?
    let temperature: [CYHourlyValue]?
    let wind: [CYHourlyWind]?
    let humidity: [CYHourlyValue]?
    let cloudrate: [CYHourlyValue]?
    let skycon: [CYHourlySkycon]?
    let pressure: [CYHourlyValue]?
    let visibility: [CYHourlyValue]?
    let dswrf: [CYHourlyValue]?
    let airQuality: CYHourlyAirQuality?

    enum CodingKeys: String, CodingKey {
        case status, description, precipitation, temperature, wind, humidity, cloudrate, skycon, pressure, visibility, dswrf
        case airQuality = "air_quality"
    }
}

// MARK: - 逐日

struct CYSunTime: Codable {
    let time: String?
}

struct CYDailyAstro: Codable {
    let date: String
    let sunrise: CYSunTime?
    let sunset: CYSunTime?
}

struct CYDailyRange: Codable {
    let date: String
    let max: Double?
    let min: Double?
    let avg: Double?
}

struct CYDailyTemperature: Codable {
    let date: String
    let max: Double?
    let min: Double?
    let avg: Double?
}

struct CYDailyWind: Codable {
    let date: String
    let max: CYWind?
    let min: CYWind?
    let avg: CYWind?
}

struct CYDailySkycon: Codable {
    let date: String
    let value: String
}

struct CYDailyAQI: Codable {
    let date: String
    let max: CYAQIValue?
    let avg: CYAQIValue?
    let min: CYAQIValue?
}

struct CYDailyAirQuality: Codable {
    let aqi: [CYDailyAQI]?
    let pm25: [CYDailyRange]?
}

struct CYDailyLifeIndex: Codable {
    let ultraviolet: [CYLifeIndexItem]?
    let carWashing: [CYLifeIndexItem]?
    let dressing: [CYLifeIndexItem]?
    let comfort: [CYLifeIndexItem]?
    let coldRisk: [CYLifeIndexItem]?
}

struct CYDaily: Codable {
    let status: String?
    let astro: [CYDailyAstro]?
    let precipitation: [CYDailyRange]?
    let temperature: [CYDailyTemperature]?
    let wind: [CYDailyWind]?
    let humidity: [CYDailyRange]?
    let cloudrate: [CYDailyRange]?
    let pressure: [CYDailyRange]?
    let visibility: [CYDailyRange]?
    let dswrf: [CYDailyRange]?
    let airQuality: CYDailyAirQuality?
    let skycon: [CYDailySkycon]?
    let skycon08h20h: [CYDailySkycon]?
    let skycon20h32h: [CYDailySkycon]?
    let lifeIndex: CYDailyLifeIndex?

    enum CodingKeys: String, CodingKey {
        case status, astro, precipitation, temperature, wind, humidity, cloudrate, pressure, visibility, dswrf, skycon
        case airQuality = "air_quality"
        case skycon08h20h = "skycon_08h_20h"
        case skycon20h32h = "skycon_20h_32h"
        case lifeIndex = "life_index"
    }
}

// MARK: - 预警（前端统一结构，兼容 v2.5 旧结构与 v3 新结构映射）

struct CYAlertItem: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let description: String
    let source: String
    let level: String?
    let location: String
    /// v3 预警自带的 RGB 十六进制色（如 "3764FF"），旧结构为 nil 时 UI 用默认橙色。
    let tintHex: String?

    var displayTitle: String {
        title.isEmpty ? "气象预警" : title
    }

    var displayDescription: String { description }
    var displaySource: String { source }
    var displayLevel: String? {
        guard let level, !level.isEmpty else { return nil }
        return level
    }
    var displayLocation: String { location }
}

// MARK: - v3 地理接口

struct CYPlaceResult: Decodable, Hashable {
    struct Location: Decodable, Hashable {
        let latitude: Double
        let longitude: Double
    }

    let name: String
    let address: String?
    let location: Location
}

struct CYReverseResult: Decodable {
    let name: String?
    let address: String?
}