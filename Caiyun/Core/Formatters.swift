import Foundation

enum CYFormat {
    static let shanghai: TimeZone = TimeZone(identifier: "Asia/Shanghai") ?? TimeZone.current

    private static let dayParser: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = shanghai
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let clockFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.timeZone = shanghai
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    static func temp(_ value: Double?) -> String {
        guard let value else { return "--°" }
        return "\(Int(value.rounded()))°"
    }

    static func percent(_ value: Double?) -> String {
        guard let value else { return "--" }
        return "\(Int((value * 100).rounded()))%"
    }

    static func clock(_ date: Date?) -> String {
        guard let date else { return "--:--" }
        return clockFormatter.string(from: date)
    }

    static func hourLabel(_ datetime: String, isFirst: Bool = false) -> String {
        if isFirst { return "现在" }
        guard let tIndex = datetime.firstIndex(of: "T") else { return datetime }
        let tail = datetime[datetime.index(after: tIndex)...]
        if tail.count >= 5 { return String(tail.prefix(5)) }
        return datetime
    }

    /// 图表横轴用的短时间标签，如 "13时"。
    static func hourShort(_ datetime: String) -> String {
        guard let tIndex = datetime.firstIndex(of: "T") else { return datetime }
        let tail = datetime[datetime.index(after: tIndex)...]
        guard tail.count >= 2, let hour = Int(tail.prefix(2)) else { return datetime }
        return "\(hour)时"
    }

    /// 详情读数用的完整时间，如 "12/18 00:00"。
    static func hourDateTime(_ datetime: String) -> String {
        let day = String(datetime.prefix(10))
        let short = shortDate(day)
        let tIndex = datetime.firstIndex(of: "T")
        var time = ""
        if let tIndex {
            let tail = datetime[datetime.index(after: tIndex)...]
            if tail.count >= 5 { time = String(tail.prefix(5)) }
        }
        return time.isEmpty ? datetime : "\(short) \(time)"
    }

    static func dayLabel(_ date: String) -> String {
        let dayKey = String(date.prefix(10))
        guard let parsed = dayParser.date(from: dayKey) else { return dayKey }
        let now = Date()
        let todayKey = dayParser.string(from: now)
        let tomorrowKey = dayParser.string(from: now.addingTimeInterval(24 * 3600))
        if dayKey == todayKey { return "今天" }
        if dayKey == tomorrowKey { return "明天" }
        return weekdayShort(parsed)
    }

    static func shortDate(_ date: String) -> String {
        let dayKey = String(date.prefix(10))
        guard let parsed = dayParser.date(from: dayKey) else { return "" }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = shanghai
        let month = calendar.component(.month, from: parsed)
        let day = calendar.component(.day, from: parsed)
        return "\(month)/\(day)"
    }

    private static func weekdayShort(_ date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = shanghai
        let weekday = calendar.component(.weekday, from: date)
        let names = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
        let index = max(0, min(names.count - 1, weekday - 1))
        return names[index]
    }

    static func windDirection(_ degrees: Double?) -> String {
        guard let degrees else { return "" }
        let names = ["北", "东北", "东", "东南", "南", "西南", "西", "西北"]
        let normalized = ((degrees.truncatingRemainder(dividingBy: 360)) + 360).truncatingRemainder(dividingBy: 360)
        let index = Int((normalized / 45.0 + 0.5).rounded(.down)) % 8
        return names[index] + "风"
    }

    static func aqiLevel(_ value: Double?) -> String {
        guard let value else { return "—" }
        switch value {
        case ...50: return "优"
        case ...100: return "良"
        case ...150: return "轻度污染"
        case ...200: return "中度污染"
        case ...300: return "重度污染"
        default: return "严重污染"
        }
    }

    static func aqiColorHex(_ value: Double?) -> String {
        guard let value else { return "8E8E93" }
        switch value {
        case ...50: return "34C759"
        case ...100: return "FFCC00"
        case ...150: return "FF9500"
        case ...200: return "FF3B30"
        case ...300: return "AF52DE"
        default: return "8B0000"
        }
    }
}