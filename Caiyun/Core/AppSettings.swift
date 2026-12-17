import SwiftUI
import Foundation

// MARK: - 显示单位

enum TemperatureUnit: String, CaseIterable, Identifiable {
    case celsius, fahrenheit

    var id: String { rawValue }
    var title: String { self == .celsius ? "摄氏度 (°C)" : "华氏度 (°F)" }
    var shortTitle: String { self == .celsius ? "°C" : "°F" }

    func convert(_ celsius: Double) -> Double {
        self == .celsius ? celsius : celsius * 9 / 5 + 32
    }
}

enum WindSpeedUnit: String, CaseIterable, Identifiable {
    case kmh, ms, mph, beaufort

    var id: String { rawValue }
    var title: String {
        switch self {
        case .kmh: return "千米/时 (km/h)"
        case .ms: return "米/秒 (m/s)"
        case .mph: return "英里/时 (mph)"
        case .beaufort: return "蒲福风级"
        }
    }
    var shortTitle: String {
        switch self {
        case .kmh: return "km/h"
        case .ms: return "m/s"
        case .mph: return "mph"
        case .beaufort: return "级"
        }
    }

    /// 接口风速单位为 km/h。
    func convert(_ kmh: Double) -> Double {
        switch self {
        case .kmh: return kmh
        case .ms: return kmh / 3.6
        case .mph: return kmh / 1.609344
        case .beaufort: return Double(WindSpeedUnit.beaufortLevel(kmh))
        }
    }

    static func beaufortLevel(_ kmh: Double) -> Int {
        let thresholds: [Double] = [1, 6, 12, 20, 29, 39, 50, 62, 75, 89, 103, 118]
        for (index, upper) in thresholds.enumerated() where kmh < upper {
            return index
        }
        return 12
    }
}

enum PressureUnit: String, CaseIterable, Identifiable {
    case hpa, mmhg, inhg

    var id: String { rawValue }
    var title: String {
        switch self {
        case .hpa: return "百帕 (hPa)"
        case .mmhg: return "毫米汞柱 (mmHg)"
        case .inhg: return "英寸汞柱 (inHg)"
        }
    }

    /// 接口气压单位为 Pa。
    func convert(_ pascal: Double) -> Double {
        let hpa = pascal / 100
        switch self {
        case .hpa: return hpa
        case .mmhg: return hpa * 0.750062
        case .inhg: return hpa * 0.02953
        }
    }

    func format(_ pascal: Double?) -> String {
        guard let pascal else { return "--" }
        let value = convert(pascal)
        switch self {
        case .hpa: return String(format: "%.0f hPa", value)
        case .mmhg: return String(format: "%.0f mmHg", value)
        case .inhg: return String(format: "%.2f inHg", value)
        }
    }
}

enum DistanceUnit: String, CaseIterable, Identifiable {
    case kilometer, mile

    var id: String { rawValue }
    var title: String { self == .kilometer ? "公里 (km)" : "英里 (mi)" }

    func convert(_ km: Double) -> Double {
        self == .kilometer ? km : km * 0.621371
    }

    func format(_ km: Double?) -> String {
        guard let km else { return "--" }
        let value = convert(km)
        if self == .kilometer {
            return value >= 10 ? String(format: "%.0f km", value) : String(format: "%.1f km", value)
        }
        return value >= 10 ? String(format: "%.0f mi", value) : String(format: "%.1f mi", value)
    }
}

enum AppAppearance: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }
    var title: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色"
        case .dark: return "深色"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

// MARK: - 首页模块

enum HomeSection: String, CaseIterable, Identifiable, Codable {
    case minutely, hourly, trend, daily, aqi, life

    var id: String { rawValue }

    var title: String {
        switch self {
        case .minutely: return "未来 2 小时降水"
        case .hourly: return "逐小时预报与温度曲线"
        case .trend: return "15 天温度趋势"
        case .daily: return "15 天逐日预报"
        case .aqi: return "空气质量"
        case .life: return "生活指数"
        }
    }

    var symbol: String {
        switch self {
        case .minutely: return "cloud.rain"
        case .hourly: return "clock"
        case .trend: return "chart.xyaxis.line"
        case .daily: return "calendar"
        case .aqi: return "aqi.medium"
        case .life: return "figure.walk"
        }
    }
}

// MARK: - 偏好设置

@MainActor
final class AppSettings: ObservableObject {
    static let defaultOrder: [HomeSection] = [.minutely, .hourly, .trend, .daily, .aqi, .life]

    private let defaults = UserDefaults.standard
    private enum Key {
        static let temperature = "caiyun.settings.temperature.v1"
        static let wind = "caiyun.settings.wind.v1"
        static let pressure = "caiyun.settings.pressure.v1"
        static let distance = "caiyun.settings.distance.v1"
        static let appearance = "caiyun.settings.appearance.v1"
        static let sectionOrder = "caiyun.settings.sectionOrder.v1"
        static let hiddenSections = "caiyun.settings.hiddenSections.v1"
    }

    @Published var temperatureUnit: TemperatureUnit {
        didSet { defaults.set(temperatureUnit.rawValue, forKey: Key.temperature) }
    }
    @Published var windUnit: WindSpeedUnit {
        didSet { defaults.set(windUnit.rawValue, forKey: Key.wind) }
    }
    @Published var pressureUnit: PressureUnit {
        didSet { defaults.set(pressureUnit.rawValue, forKey: Key.pressure) }
    }
    @Published var distanceUnit: DistanceUnit {
        didSet { defaults.set(distanceUnit.rawValue, forKey: Key.distance) }
    }
    @Published var appearance: AppAppearance {
        didSet { defaults.set(appearance.rawValue, forKey: Key.appearance) }
    }
    @Published var sectionOrder: [HomeSection] {
        didSet { saveSections() }
    }
    @Published var hiddenSections: Set<HomeSection> {
        didSet { saveSections() }
    }

    var visibleSections: [HomeSection] {
        sectionOrder.filter { !hiddenSections.contains($0) }
    }

    init() {
        let d = UserDefaults.standard
        temperatureUnit = TemperatureUnit(rawValue: d.string(forKey: Key.temperature) ?? "") ?? .celsius
        windUnit = WindSpeedUnit(rawValue: d.string(forKey: Key.wind) ?? "") ?? .kmh
        pressureUnit = PressureUnit(rawValue: d.string(forKey: Key.pressure) ?? "") ?? .hpa
        distanceUnit = DistanceUnit(rawValue: d.string(forKey: Key.distance) ?? "") ?? .kilometer
        appearance = AppAppearance(rawValue: d.string(forKey: Key.appearance) ?? "") ?? .system

        if let orderRaw = d.stringArray(forKey: Key.sectionOrder) {
            let decoded = orderRaw.compactMap(HomeSection.init(rawValue:))
            let missing = Self.defaultOrder.filter { !decoded.contains($0) }
            sectionOrder = decoded + missing
        } else {
            sectionOrder = Self.defaultOrder
        }
        let hiddenRaw = d.stringArray(forKey: Key.hiddenSections) ?? []
        hiddenSections = Set(hiddenRaw.compactMap(HomeSection.init(rawValue:)))
    }

    private func saveSections() {
        defaults.set(sectionOrder.map(\.rawValue), forKey: Key.sectionOrder)
        defaults.set(hiddenSections.map(\.rawValue), forKey: Key.hiddenSections)
    }

    func setVisible(_ visible: Bool, for section: HomeSection) {
        if visible {
            hiddenSections.remove(section)
        } else {
            hiddenSections.insert(section)
        }
    }

    func moveSections(from offsets: IndexSet, to destination: Int) {
        sectionOrder.move(fromOffsets: offsets, toOffset: destination)
    }

    func resetSections() {
        sectionOrder = Self.defaultOrder
        hiddenSections = []
    }

    // MARK: 格式化

    func temperature(_ celsius: Double?) -> String {
        guard let celsius else { return "--°" }
        return "\(Int(temperatureUnit.convert(celsius).rounded()))°"
    }

    func temperatureNumber(_ celsius: Double) -> Double {
        temperatureUnit.convert(celsius)
    }

    func windSpeed(_ kmh: Double?) -> String {
        guard let kmh else { return "--" }
        switch windUnit {
        case .kmh:
            return "\(Int(kmh.rounded())) km/h"
        case .ms:
            return String(format: "%.1f m/s", kmh / 3.6)
        case .mph:
            return String(format: "%.1f mph", kmh / 1.609344)
        case .beaufort:
            return "\(WindSpeedUnit.beaufortLevel(kmh)) 级"
        }
    }

    func windSpeedNumber(_ kmh: Double) -> Double {
        windUnit.convert(kmh)
    }

    func pressure(_ pascal: Double?) -> String {
        pressureUnit.format(pascal)
    }

    func visibility(_ km: Double?) -> String {
        distanceUnit.format(km)
    }
}