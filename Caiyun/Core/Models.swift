import Foundation

// 彩云天气 v2.5 weather 接口数据模型。
// 字段结构参考官方 v2.5 返回与 MIT 许可的 YuanLinStudio/CaiyunWeather（见 THIRD_PARTY_NOTICES.md），
// 为适配 H5 匿名网关返回做了精简与容错处理。

/// 服务端同一字段在不同接口里可能是数字或字符串，统一转成字符串。
struct FlexibleString: Decodable, Hashable {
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
}

// MARK: - 顶层

struct CYEnvelope: Decodable {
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

struct CYResult: Decodable {
    let alert: CYAlert?
    let realtime: CYRealtime?
    let minutely: CYMinutely?
    let hourly: CYHourly?
    let daily: CYDaily?
    let forecastKeypoint: String?

    enum CodingKeys: String, CodingKey {
        case alert, realtime, minutely, hourly, daily
        case forecastKeypoint = "forecast_keypoint"
    }
}

// MARK: - 通用小结构

struct CYWind: Decodable, Hashable {
    let speed: Double?
    let direction: Double?
}

struct CYAQIValue: Decodable, Hashable {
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
}

struct CYAQIDescription: Decodable {
    let chn: String?
    let usa: String?
}

struct CYLifeIndexItem: Decodable, Hashable {
    let date: String?
    let index: FlexibleString?
    let desc: String?
}

// MARK: - 实况

struct CYLocalPrecipitation: Decodable {
    let status: String?
    let datasource: String?
    let intensity: Double?
}

struct CYNearestPrecipitation: Decodable {
    let status: String?
    let distance: Double?
    let intensity: Double?
}

struct CYPrecipitation: Decodable {
    let local: CYLocalPrecipitation?
    let nearest: CYNearestPrecipitation?
}

struct CYAirQuality: Decodable {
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

struct CYRealtimeLifeIndex: Decodable {
    let ultraviolet: CYLifeIndexItem?
    let comfort: CYLifeIndexItem?
}

struct CYRealtime: Decodable {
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

struct CYMinutely: Decodable {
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

struct CYHourlyValue: Decodable {
    let datetime: String
    let value: Double
}

struct CYHourlySkycon: Decodable {
    let datetime: String
    let value: String
}

struct CYHourlyWind: Decodable {
    let datetime: String
    let speed: Double?
    let direction: Double?
}

struct CYHourlyAQI: Decodable {
    let datetime: String
    let value: CYAQIValue
}

struct CYHourlyAirQuality: Decodable {
    let aqi: [CYHourlyAQI]?
    let pm25: [CYHourlyValue]?
}

struct CYHourly: Decodable {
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

struct CYSunTime: Decodable {
    let time: String?
}

struct CYDailyAstro: Decodable {
    let date: String
    let sunrise: CYSunTime?
    let sunset: CYSunTime?
}

struct CYDailyRange: Decodable {
    let date: String
    let max: Double?
    let min: Double?
    let avg: Double?
}

struct CYDailyTemperature: Decodable {
    let date: String
    let max: Double?
    let min: Double?
    let avg: Double?
}

struct CYDailyWind: Decodable {
    let date: String
    let max: CYWind?
    let min: CYWind?
    let avg: CYWind?
}

struct CYDailySkycon: Decodable {
    let date: String
    let value: String
}

struct CYDailyAQI: Decodable {
    let date: String
    let max: CYAQIValue?
    let avg: CYAQIValue?
    let min: CYAQIValue?
}

struct CYDailyAirQuality: Decodable {
    let aqi: [CYDailyAQI]?
    let pm25: [CYDailyRange]?
}

struct CYDailyLifeIndex: Decodable {
    let ultraviolet: [CYLifeIndexItem]?
    let carWashing: [CYLifeIndexItem]?
    let dressing: [CYLifeIndexItem]?
    let comfort: [CYLifeIndexItem]?
    let coldRisk: [CYLifeIndexItem]?
}

struct CYDaily: Decodable {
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

// MARK: - 预警

struct CYAlert: Decodable {
    let status: String?
    let content: [CYAlertItem]?
}

struct CYAlertItem: Decodable, Identifiable {
    let rawId: FlexibleString?
    let rawAlertId: FlexibleString?
    let rawTitle: FlexibleString?
    let rawType: FlexibleString?
    let rawLevel: FlexibleString?
    let rawStatus: FlexibleString?
    let rawDescription: FlexibleString?
    let rawSource: FlexibleString?
    let rawLocation: FlexibleString?
    let rawPublishTime: FlexibleString?
    let rawCode: FlexibleString?
    let rawAdcode: FlexibleString?
    let rawProvince: FlexibleString?
    let rawCity: FlexibleString?
    let rawCounty: FlexibleString?

    enum CodingKeys: String, CodingKey {
        case rawId = "id"
        case rawAlertId = "alertId"
        case rawTitle = "title"
        case rawType = "type"
        case rawLevel = "level"
        case rawStatus = "status"
        case rawDescription = "description"
        case rawSource = "source"
        case rawLocation = "location"
        case rawPublishTime = "publish_time"
        case rawCode = "code"
        case rawAdcode = "adcode"
        case rawProvince = "province"
        case rawCity = "city"
        case rawCounty = "county"
    }

    var id: String {
        if let v = rawId?.value, !v.isEmpty { return v }
        if let v = rawAlertId?.value, !v.isEmpty { return v }
        return "\(rawTitle?.value ?? "")|\(rawPublishTime?.value ?? "")|\(rawLocation?.value ?? "")"
    }

    var displayTitle: String {
        let t = rawTitle?.value ?? ""
        return t.isEmpty ? "气象预警" : t
    }

    var displayDescription: String { rawDescription?.value ?? "" }
    var displaySource: String { rawSource?.value ?? "" }
    var displayLevel: String? {
        let v = rawLevel?.value ?? ""
        return v.isEmpty ? nil : v
    }
    var displayLocation: String {
        let parts = [rawProvince?.value, rawCity?.value, rawCounty?.value].compactMap { $0 }.filter { !$0.isEmpty }
        if !parts.isEmpty { return parts.joined(separator: " ") }
        return rawLocation?.value ?? ""
    }
}