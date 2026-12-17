import SwiftUI

enum HourlyMetric: String, CaseIterable, Identifiable {
    case temperature, precipitation, wind, humidity, pressure, visibility, cloudrate, aqi

    var id: String { rawValue }
    var title: String {
        switch self {
        case .temperature: return "温度"
        case .precipitation: return "降水"
        case .wind: return "风速"
        case .humidity: return "湿度"
        case .pressure: return "气压"
        case .visibility: return "能见度"
        case .cloudrate: return "云量"
        case .aqi: return "AQI"
        }
    }
    var symbol: String {
        switch self {
        case .temperature: return "thermometer.medium"
        case .precipitation: return "cloud.rain"
        case .wind: return "wind"
        case .humidity: return "humidity.fill"
        case .pressure: return "gauge.with.dots.needle.33percent"
        case .visibility: return "eye.fill"
        case .cloudrate: return "cloud.fill"
        case .aqi: return "aqi.medium"
        }
    }
    var barMode: Bool { self == .precipitation }
}

enum HourlyRange: Int, CaseIterable, Identifiable {
    case day24 = 24
    case day48 = 48
    var id: Int { rawValue }
    var title: String { self == .day24 ? "24 小时" : "48 小时" }
}

struct HourlyDetailView: View {
    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    let cityName: String?
    let hourly: CYHourly?

    @State private var metric: HourlyMetric
    @State private var range: HourlyRange = .day24
    @State private var selectedIndex: Int? = 0

    init(cityName: String?, hourly: CYHourly?, initialMetric: HourlyMetric = .temperature, initialIndex: Int = 0) {
        self.cityName = cityName
        self.hourly = hourly
        _metric = State(initialValue: initialMetric)
        _selectedIndex = State(initialValue: max(initialIndex, 0))
    }

    private var allPoints: [HourlyPoint] {
        hourly?.hourlyPoints ?? []
    }

    private var points: [HourlyPoint] {
        Array(allPoints.prefix(range.rawValue))
    }

    private var selectedPoint: HourlyPoint? {
        guard !points.isEmpty else { return nil }
        let index = min(max(selectedIndex ?? 0, 0), points.count - 1)
        return points[index]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if points.isEmpty {
                    ContentUnavailableView("暂无逐小时数据", systemImage: "clock.badge.exclamationmark")
                        .padding(.top, 80)
                } else {
                    VStack(spacing: 14) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(HourlyMetric.allCases) { item in
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.18)) {
                                            metric = item
                                        }
                                    } label: {
                                        HStack(spacing: 5) {
                                            Image(systemName: item.symbol)
                                                .font(.caption2.weight(.semibold))
                                            Text(item.title)
                                                .font(.footnote.weight(.semibold))
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .foregroundStyle(metric == item ? Color.white : CYTheme.secondaryText)
                                        .background(
                                            metric == item ? CYTheme.accent : CYTheme.tileBackground,
                                            in: Capsule()
                                        )
                                        .contentShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityAddTraits(metric == item ? .isSelected : [])
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                        .accessibilityLabel("数据指标")

                        Picker("时间范围", selection: $range) {
                            ForEach(HourlyRange.allCases) { item in
                                Text(item.title).tag(item)
                            }
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal, 16)
                        .onChange(of: range) { _, _ in
                            selectedIndex = 0
                        }

                        if let point = selectedPoint {
                            readout(point)
                                .padding(.horizontal, 16)
                        }

                        chartCard
                            .padding(.horizontal, 16)

                        Text("左右滑动曲线可查看更远时刻，按住曲线可读取对应时刻的详细数据。")
                            .font(.caption2)
                            .foregroundStyle(CYTheme.tertiaryText)
                            .padding(.horizontal, 16)
                    }
                    .padding(.vertical, 12)
                }
            }
            .background(CYTheme.pageBackground.ignoresSafeArea())
            .navigationTitle(cityName.map { "\($0) · 逐小时" } ?? "逐小时详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    // MARK: - 读数卡片

    private func readout(_ point: HourlyPoint) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                WeatherIcon(
                    code: point.skycon,
                    isNight: SkyconStyle.isNight(datetime: point.datetime),
                    size: 36
                )
                VStack(alignment: .leading, spacing: 2) {
                    Text(point.detailTime)
                        .font(.headline)
                        .monospacedDigit()
                    Text(SkyconStyle.name(point.skycon))
                        .font(.caption)
                        .foregroundStyle(CYTheme.secondaryText)
                }
                Spacer(minLength: 8)
                Text(readoutValue(point))
                    .font(.system(.title2, design: .rounded).weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(metric == .aqi ? Color.cyHex(CYFormat.aqiColorHex(point.aqiChn)) : Color.primary)
            }

            Divider()

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                SmallInfoCell(title: "温度", value: settings.temperature(point.temperature))
                SmallInfoCell(title: "天气", value: SkyconStyle.name(point.skycon))
                SmallInfoCell(title: "降水", value: precipitationText(point))
                SmallInfoCell(title: "降水概率", value: probabilityText(point))
                SmallInfoCell(title: "风速", value: windText(point))
                SmallInfoCell(title: "湿度", value: CYFormat.percent(point.humidity))
                SmallInfoCell(title: "云量", value: CYFormat.percent(point.cloudrate))
                SmallInfoCell(title: "气压", value: settings.pressure(point.pressure))
                SmallInfoCell(title: "能见度", value: settings.visibility(point.visibility))
                SmallInfoCell(title: "空气质量", value: aqiText(point.aqiChn))
                SmallInfoCell(title: "PM2.5", value: point.pm25.map { String(format: "%.0f μg/m³", $0) } ?? "--")
            }
        }
        .cyCard()
    }

    // MARK: - 图表卡片

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionTitle(title: "\(range.title)\(metric.title)曲线", systemImage: metric.symbol)
                Spacer()
                if metric == .precipitation {
                    Text("柱高 = 小时降水量（\(settings.precipitationUnit.shortTitle)）")
                        .font(.caption2)
                        .foregroundStyle(CYTheme.tertiaryText)
                }
            }

            let values = metricValues()
            let tint = metricTint()
            ScrollableTrendChart(
                values: values,
                labels: chartLabels,
                tint: tint,
                barMode: metric.barMode,
                visibleCount: range.rawValue,
                axisWidth: 46,
                valueFormatter: { metricFormatter($0) },
                bubbleTitle: { index in
                    guard index >= 0, index < points.count else { return "" }
                    return points[index].detailTime
                },
                initialIndex: selectedIndex,
                selectedIndex: $selectedIndex
            )
            .frame(height: 250)

            summaryRow(values)
        }
        .cyCard()
    }

    private func summaryRow(_ values: [Double]) -> some View {
        let maxValue = values.max()
        let minValue = values.min()
        let avgValue = values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
        return HStack(spacing: 8) {
            summaryCell("最高", maxValue)
            summaryCell("最低", minValue)
            summaryCell("平均", avgValue)
        }
    }

    private func summaryCell(_ title: String, _ value: Double?) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(CYTheme.secondaryText)
            Text(value.map(metricFormatter) ?? "--")
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - 数据转换

    private var chartLabels: [ChartLabel] {
        guard !points.isEmpty else { return [] }
        let step = 6
        var labels: [ChartLabel] = []
        for index in stride(from: 0, to: points.count, by: step) {
            let text: String
            if index == 0 {
                text = "现在"
            } else if points[index].hour == 0 {
                text = points[index].shortDate
            } else {
                text = points[index].shortHour
            }
            labels.append(ChartLabel(index: index, text: text))
        }
        return labels
    }

    private func rawValue(_ point: HourlyPoint, metric: HourlyMetric) -> Double? {
        switch metric {
        case .temperature:
            return point.temperature.map(settings.temperatureNumber)
        case .precipitation:
            return point.precipitation.map { settings.precipitationUnit.value($0) }
        case .wind:
            return point.windSpeed.map(settings.windSpeedNumber)
        case .humidity:
            return point.humidity.map { $0 * 100 }
        case .pressure:
            return point.pressure.map { settings.pressureUnit.value($0) }
        case .visibility:
            return point.visibility.map { settings.distanceUnit.convert($0) }
        case .cloudrate:
            return point.cloudrate.map { $0 * 100 }
        case .aqi:
            return point.aqiChn
        }
    }

    private func metricValues() -> [Double] {
        var last: Double?
        return points.map { point in
            if let value = rawValue(point, metric: metric) {
                last = value
                return value
            }
            return last ?? 0
        }
    }

    private func metricTint() -> Color {
        switch metric {
        case .temperature: return Color(red: 0.99, green: 0.58, blue: 0.18)
        case .precipitation: return CYTheme.accent
        case .wind: return Color(red: 0.26, green: 0.66, blue: 0.72)
        case .humidity: return Color(red: 0.22, green: 0.64, blue: 0.90)
        case .pressure: return Color(red: 0.55, green: 0.50, blue: 0.86)
        case .visibility: return Color(red: 0.18, green: 0.62, blue: 0.58)
        case .cloudrate: return Color(red: 0.52, green: 0.60, blue: 0.68)
        case .aqi: return Color.cyHex(CYFormat.aqiColorHex(selectedPoint?.aqiChn))
        }
    }

    private func metricFormatter(_ value: Double) -> String {
        switch metric {
        case .temperature:
            return "\(Int(value.rounded()))°"
        case .precipitation:
            let suffix = settings.precipitationUnit.shortTitle
            return String(format: value >= 10 ? "%.0f %@" : "%.1f %@", value, suffix)
        case .wind:
            switch settings.windUnit {
            case .kmh: return "\(Int(value.rounded())) km/h"
            case .ms: return String(format: "%.1f m/s", value)
            case .mph: return String(format: "%.1f mph", value)
            case .beaufort: return "\(Int(value.rounded())) 级"
            }
        case .humidity:
            return "\(Int(value.rounded()))%"
        case .pressure:
            switch settings.pressureUnit {
            case .hpa: return String(format: "%.0f hPa", value)
            case .mmhg: return String(format: "%.0f mmHg", value)
            case .inhg: return String(format: "%.2f inHg", value)
            }
        case .visibility:
            let suffix = settings.distanceUnit == .kilometer ? "km" : "mi"
            return String(format: value >= 10 ? "%.0f %@" : "%.1f %@", value, suffix)
        case .cloudrate:
            return "\(Int(value.rounded()))%"
        case .aqi:
            return "\(Int(value.rounded()))"
        }
    }

    private func readoutValue(_ point: HourlyPoint) -> String {
        switch metric {
        case .temperature:
            return settings.temperature(point.temperature)
        case .precipitation:
            return settings.precipitation(point.precipitation)
        case .wind:
            return settings.windSpeed(point.windSpeed)
        case .humidity:
            return CYFormat.percent(point.humidity)
        case .pressure:
            return settings.pressure(point.pressure)
        case .visibility:
            return settings.visibility(point.visibility)
        case .cloudrate:
            return CYFormat.percent(point.cloudrate)
        case .aqi:
            return point.aqiChn.map { "\(Int($0.rounded()))" } ?? "--"
        }
    }

    private func precipitationText(_ point: HourlyPoint) -> String {
        settings.precipitation(point.precipitation)
    }

    private func probabilityText(_ point: HourlyPoint) -> String {
        guard let value = point.precipitationProbability else { return "--" }
        return "\(Int(value.rounded()))%"
    }

    private func windText(_ point: HourlyPoint) -> String {
        let direction = CYFormat.windDirection(point.windDirection)
        let speed = settings.windSpeed(point.windSpeed)
        if direction.isEmpty { return speed }
        return "\(direction) \(speed)"
    }

    private func aqiText(_ value: Double?) -> String {
        guard let value else { return "--" }
        return "\(Int(value.rounded())) \(CYFormat.aqiLevel(value))"
    }
}