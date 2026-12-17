import SwiftUI

enum SkyconStyle {
    static func name(_ code: String?) -> String {
        switch code ?? "" {
        case "CLEAR_DAY", "CLEAR_NIGHT": return "晴"
        case "PARTLY_CLOUDY_DAY", "PARTLY_CLOUDY_NIGHT": return "多云"
        case "CLOUDY": return "阴"
        case "LIGHT_HAZE": return "轻度霾"
        case "MODERATE_HAZE": return "中度霾"
        case "HEAVY_HAZE": return "重度霾"
        case "LIGHT_RAIN": return "小雨"
        case "MODERATE_RAIN": return "中雨"
        case "HEAVY_RAIN": return "大雨"
        case "STORM_RAIN": return "暴雨"
        case "FOG": return "雾"
        case "LIGHT_SNOW": return "小雪"
        case "MODERATE_SNOW": return "中雪"
        case "HEAVY_SNOW": return "大雪"
        case "STORM_SNOW": return "暴雪"
        case "DUST": return "浮尘"
        case "SAND": return "沙尘"
        case "WIND": return "大风"
        case "HAIL": return "冰雹"
        default: return "未知"
        }
    }

    static func symbol(_ code: String?) -> String {
        switch code ?? "" {
        case "CLEAR_DAY": return "sun.max.fill"
        case "CLEAR_NIGHT": return "moon.stars.fill"
        case "PARTLY_CLOUDY_DAY": return "cloud.sun.fill"
        case "PARTLY_CLOUDY_NIGHT": return "cloud.moon.fill"
        case "CLOUDY": return "cloud.fill"
        case "LIGHT_HAZE", "MODERATE_HAZE", "HEAVY_HAZE": return "sun.haze.fill"
        case "LIGHT_RAIN": return "cloud.drizzle.fill"
        case "MODERATE_RAIN": return "cloud.rain.fill"
        case "HEAVY_RAIN", "STORM_RAIN": return "cloud.heavyrain.fill"
        case "FOG": return "cloud.fog.fill"
        case "LIGHT_SNOW", "MODERATE_SNOW": return "cloud.snow.fill"
        case "HEAVY_SNOW", "STORM_SNOW": return "wind.snow"
        case "DUST", "SAND": return "sun.haze.fill"
        case "WIND": return "wind"
        case "HAIL": return "cloud.hail.fill"
        default: return "cloud.fill"
        }
    }

    static func tint(_ code: String?) -> Color {
        switch code ?? "" {
        case "CLEAR_DAY": return Color.cyHex("F5A623")
        case "CLEAR_NIGHT": return Color.cyHex("5B6CF0")
        case "PARTLY_CLOUDY_DAY": return Color.cyHex("F5A623")
        case "PARTLY_CLOUDY_NIGHT": return Color.cyHex("6B7CE0")
        case "LIGHT_HAZE", "MODERATE_HAZE", "HEAVY_HAZE", "DUST", "SAND": return Color.cyHex("B08150")
        case "LIGHT_RAIN", "MODERATE_RAIN", "HEAVY_RAIN", "STORM_RAIN": return Color.cyHex("2F7BFF")
        case "FOG": return Color.cyHex("8E97A6")
        case "LIGHT_SNOW", "MODERATE_SNOW", "HEAVY_SNOW", "STORM_SNOW": return Color.cyHex("6FA8FF")
        case "WIND": return Color.cyHex("63A7B8")
        case "HAIL": return Color.cyHex("7BA7D9")
        default: return Color.cyHex("6E8CA0")
        }
    }
}