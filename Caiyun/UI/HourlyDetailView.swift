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
    @State private var chartInitialIndex: Int?

    init(cityName: String?, hourly: CYHourly?, initialMetric: HourlyMetric = .temperature, initialIndex: Int = 0) {
        self.cityName = cityName
        self.hourly = hourly
        _metric = State(initialValue: initialMetric)
        _selectedIndex = State(initialValue: max(initialIndex, 0))
        _chartInitialIndex = State(initialValue: max(initialIndex, 0))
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
                    VStack(spacing: 12) {
                        metricSelector
                        rangePicker

                        if let point = selectedPoint {
                            heroCard(point)
                                .padding(.horizontal, 16)
                        }

                        chartCard
                            .padding(.horizontal, 16)

                        if let point = selectedPoint {
                            hourDetailCards(point)
                                .padding(.horizontal, 16)
                        }

                        Text("左右滑动曲线会自动选中视口中心的时刻，也可直接点按数据点；读数与曲线保持同步。")
                            .font(.caption2)
                            .foregroundStyle(CYTheme.tertiaryText)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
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
            .onChange(of: metric) { _, _ in
                selectedIndex = 0
                chartInitialIndex = 0
            }
            .onChange(of: range) { _, _ in
                selectedIndex = 0
                chartInitialIndex = 0
            }
        }
    }

    // MARK: - 指标与时间范围

    private var metricSelector: some View {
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
                    .buttonStyle(CardPressStyle(scale: 0.95))
                    .accessibilityAddTraits(metric == item ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16)
        }
        .accessibilityLabel("数据指标")
    }

    private var rangePicker: some View {
        Picker("时间范围", selection: $range) {
            ForEach(HourlyRange.allCases) { item in
                Text(item.title).tag(item)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 16)
    }

    // MARK: - 选中时刻 Hero

    private func heroCard(_ point: HourlyPoint) -> some View {
        let valueColor: Color = metric == .aqi ? Color.cyHex(CYFormat.aqiColorHex(point.aqiChn)) : Color.primary
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(point.detailTime)
                        .font(.headline.weight(.semibold))
                        .monospacedDigit()
                    Text(SkyconStyle.name(point.skycon))
                        .font(.caption)
                        .foregroundStyle(CYTheme.secondaryText)
                }
                Spacer(minLength: 4)
                WeatherIcon(
                    code: point.skycon,
                    isNight: SkyconStyle.isNight(datetime: point.datetime),
                    size: 44
                )
                .accessibilityHidden(true)
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(readoutValue(point))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(valueColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .contentTransition(.numericText())
                Text(metric.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(CYTheme.secondaryText)
                Spacer(minLength: 0)
            }

            HStack(spacing: 6) {
                quickChip("温度", settings.temperature(point.temperature))
                quickChip("降水概率", probabilityText(point))
                quickChip("风速", settings.windSpeed(point.windSpeed))
                quickChip("湿度", CYFormat.percent(point.humidity))
            }
        }
        .cyCard()
    }

    private func quickChip(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.system(size: 9))
                .foregroundStyle(CYTheme.tertiaryText)
                .lineLimit(1)
            Text(value)
                .font(.caption2.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.65)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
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
                visibleCount: min(range.rawValue, 12),
                axisWidth: 44,
                valueFormatter: { metricFormatter($0) },
                bubbleTitle: { index in
                    guard index >= 0, index < points.count else { return "" }
                    return points[index].detailTime
                },
                initialIndex: chartInitialIndex,
                selectedIndex: $selectedIndex
            )
            .frame(height: 240)
            .id("\(metric.rawValue)-\(range.rawValue)")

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
                .minimumScaleFactor(0.7)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: - 该小时详细数据

    private func hourDetailCards(_ point: HourlyPoint) -> some View {
        let aqiTint = Color.cyHex(CYFormat.aqiColorHex(point.aqiChn))
        return VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "\(point.timeLabel) 详细数据", systemImage: "list.bullet")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                DetailMetricCard(
                    systemImage: "umbrella.fill",
                    title: "降水概率",
                    value: probabilityText(point),
                    detail: "该小时降水可能性",
                    tint: .blue,
                    progress: point.precipitationProbability.map { min(max($0 / 100, 0), 1) }
                )
                DetailMetricCard(
                    systemImage: "drop.fill",
                    title: "降水量",
                    value: settings.precipitation(point.precipitation),
                    detail: "该小时预计降水量",
                    tint: .blue,
                    progress: point.precipitation.map { min(max($0 / 20, 0), 1) }
                )
                DetailMetricCard(
                    systemImage: "wind",
                    title: "风速",
                    value: settings.windSpeed(point.windSpeed),
                    detail: windDirectionText(point),
                    tint: Color(red: 0.20, green: 0.68, blue: 0.66),
                    progress: point.windSpeed.map { min(max($0 / 60, 0), 1) }
                )
                DetailMetricCard(
                    systemImage: "humidity.fill",
                    title: "湿度",
                    value: CYFormat.percent(point.humidity),
                    detail: "相对湿度",
                    tint: .cyan,
                    progress: point.humidity.map { min(max($0 / 100, 0), 1) }
                )
                DetailMetricCard(
                    systemImage: "gauge.with.dots.needle.33percent",
                    title: "气压",
                    value: settings.pressure(point.pressure),
                    detail: "海平面气压",
                    tint: .indigo
                )
                DetailMetricCard(
                    systemImage: "aqi.medium",
                    title: "空气质量",
                    value: aqiText(point.aqiChn),
                    detail: "中国标准 AQI",
                    tint: aqiTint,
                    progress: point.aqiChn.map { min(max($0 / 300, 0), 1) }
                )
            }

            Divider().opacity(0.5)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                MetricTile(systemImage: "eye.fill", title: "能见度", value: settings.visibility(point.visibility))
                MetricTile(systemImage: "cloud.fill", title: "云量", value: CYFormat.percent(point.cloudrate))
                MetricTile(systemImage: "aqi.medium", title: "PM2.5", value: point.pm25.map { "\(Int($0.rounded())) μg/m³" } ?? "--")
                MetricTile(systemImage: "sun.max.fill", title: "天气现象", value: SkyconStyle.name(point.skycon))
            }
        }
        .cyCard()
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

    private func probabilityText(_ point: HourlyPoint) -> String {
        guard let value = point.precipitationProbability else { return "--" }
        return "\(Int(value.rounded()))%"
    }

    private func windDirectionText(_ point: HourlyPoint) -> String {
        let direction = CYFormat.windDirection(point.windDirection)
        return direction.isEmpty ? "风向" : direction
    }

    private func aqiText(_ value: Double?) -> String {
        guard let value else { return "--" }
        return "\(Int(value.rounded())) \(CYFormat.aqiLevel(value))"
    }
}