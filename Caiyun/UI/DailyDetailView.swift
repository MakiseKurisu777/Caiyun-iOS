import SwiftUI

struct DailyDetailView: View {
    let day: DailyPoint
    let daily: CYDaily?
    let cityName: String?

    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss
    @State private var selectedDayID: String

    init(day: DailyPoint, daily: CYDaily?, cityName: String?) {
        self.day = day
        self.daily = daily
        self.cityName = cityName
        let list = daily?.dailyPoints(limit: 15) ?? [day]
        let initial = list.first(where: { $0.id == day.id })?.id ?? day.id
        _selectedDayID = State(initialValue: initial)
    }

    private var days: [DailyPoint] {
        let list = daily?.dailyPoints(limit: 15) ?? []
        return list.isEmpty ? [day] : list
    }

    private var current: DailyPoint {
        days.first(where: { $0.id == selectedDayID }) ?? day
    }

    private var globalMin: Double { days.map(\.min).min() ?? current.min }
    private var globalMax: Double { days.map(\.max).max() ?? current.max }

    private var maxDayLength: Double {
        days.compactMap { dayLengthMinutes(for: $0) }.map { Double($0) }.max() ?? 1
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if days.count > 1 {
                        dateStrip
                    }
                    heroCard
                    detailCard
                    Text("逐日预报数据来自彩云天气，单位可在设置中调整。")
                        .font(.caption2)
                        .foregroundStyle(CYTheme.tertiaryText)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 4)
                }
                .padding(.vertical, 12)
            }
            .background(CYTheme.pageBackground.ignoresSafeArea())
            .navigationTitle(cityName.map { "\($0) · \(current.label)" } ?? "\(current.label)详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    // MARK: - 日期选择条

    private var dateStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(days) { item in
                    let selected = item.id == current.id
                    Button {
                        withAnimation(.snappy(duration: 0.25)) {
                            selectedDayID = item.id
                        }
                    } label: {
                        VStack(spacing: 4) {
                            Text(item.id == days.first?.id ? "今天" : item.label)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(selected ? CYTheme.accent : CYTheme.secondaryText)
                                .lineLimit(1)
                            Text(item.shortDate)
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                            WeatherIcon(code: item.skycon, size: 22)
                                .frame(height: 24)
                            Text("\(settings.temperature(item.min)) / \(settings.temperature(item.max))")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(CYTheme.secondaryText)
                                .monospacedDigit()
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 8)
                        .frame(width: 68)
                        .background(
                            selected ? CYTheme.accent.opacity(0.14) : CYTheme.cardBackground,
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(selected ? CYTheme.accent.opacity(0.55) : Color.primary.opacity(0.05), lineWidth: 1)
                        )
                    }
                    .buttonStyle(CardPressStyle(scale: 0.96))
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Hero

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(current.label) \(current.shortDate)")
                        .font(.headline.weight(.semibold))
                    Text(SkyconStyle.name(current.skycon))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(CYTheme.secondaryText)
                }
                Spacer(minLength: 4)
                WeatherIcon(code: current.skycon, size: 54)
                    .accessibilityHidden(true)
            }

            HStack(alignment: .firstTextBaseline, spacing: 12) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("最高")
                        .font(.caption)
                        .foregroundStyle(CYTheme.secondaryText)
                    Text(settings.temperature(current.max))
                        .font(.system(size: 46, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("最低")
                        .font(.caption)
                        .foregroundStyle(CYTheme.secondaryText)
                    Text(settings.temperature(current.min))
                        .font(.system(size: 32, weight: .medium, design: .rounded))
                        .foregroundStyle(CYTheme.secondaryText)
                        .monospacedDigit()
                }
                Spacer(minLength: 0)
                if let comparison = comparisonText(for: current) {
                    Text(comparison)
                        .font(.caption2)
                        .foregroundStyle(CYTheme.secondaryText)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 96, alignment: .trailing)
                }
            }

            temperatureRangeBar

            if current.sunrise != nil || current.sunset != nil {
                HStack(spacing: 10) {
                    Label("日出 \(current.sunrise ?? "--")", systemImage: "sunrise.fill")
                        .foregroundStyle(.orange)
                    Spacer(minLength: 4)
                    Label("日落 \(current.sunset ?? "--")", systemImage: "sunset.fill")
                        .foregroundStyle(.indigo)
                }
                .font(.caption.weight(.medium))
                .monospacedDigit()
            }
        }
        .cyCard()
        .padding(.horizontal, 16)
    }

    /// 15 天统一温标下的当日高低温区间条。
    private var temperatureRangeBar: some View {
        let span = max(globalMax - globalMin, 1)
        let lowRatio = min(max((current.min - globalMin) / span, 0), 1)
        let highRatio = min(max((current.max - globalMin) / span, 0), 1)
        return VStack(spacing: 4) {
            GeometryReader { geo in
                let width = geo.size.width
                let start = width * CGFloat(lowRatio)
                let length = max(width * CGFloat(highRatio - lowRatio), 8)
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.08))
                        .frame(height: 6)
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color.blue.opacity(0.65), Color.orange.opacity(0.85)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: min(length, max(width - start, 1)), height: 6)
                        .offset(x: min(start, max(width - 8, 0)))
                }
                .frame(maxHeight: .infinity)
            }
            .frame(height: 10)

            HStack {
                Text("15 天最低 \(settings.temperature(globalMin))")
                Spacer()
                Text("15 天最高 \(settings.temperature(globalMax))")
            }
            .font(.caption2)
            .foregroundStyle(CYTheme.tertiaryText)
            .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - 视觉化详情卡片

    private var detailCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "当日详情", systemImage: "square.grid.2x2")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                DetailMetricCard(
                    systemImage: "drop.fill",
                    title: "降水量",
                    value: settings.precipitation(current.precipitation),
                    detail: "范围 \(precipitationRangeText)",
                    tint: .blue,
                    progress: precipitationProgress
                )
                DetailMetricCard(
                    systemImage: "humidity.fill",
                    title: "湿度",
                    value: CYFormat.percent(current.humidity),
                    detail: "全天平均相对湿度",
                    tint: .blue,
                    progress: current.humidity.map { min(max($0 / 100, 0), 1) }
                )
                DetailMetricCard(
                    systemImage: "wind",
                    title: "风",
                    value: settings.windSpeed(current.windSpeed),
                    detail: windDetail,
                    tint: Color(red: 0.20, green: 0.68, blue: 0.66),
                    progress: current.windSpeed.map { min(max($0 / 60, 0), 1) }
                )
                DetailMetricCard(
                    systemImage: "aqi.medium",
                    title: "空气质量",
                    value: aqiText(current.aqi),
                    detail: aqiDetail,
                    tint: aqiTint,
                    progress: current.aqi.map { min(max($0 / 300, 0), 1) }
                )
                DetailMetricCard(
                    systemImage: "cloud.fill",
                    title: "云量",
                    value: CYFormat.percent(current.cloudrate),
                    detail: "全天平均云量",
                    tint: .gray,
                    progress: current.cloudrate.map { min(max($0 / 100, 0), 1) }
                )
                DetailMetricCard(
                    systemImage: "eye.fill",
                    title: "能见度",
                    value: settings.visibility(current.visibility),
                    detail: visibilityDetail,
                    tint: .cyan,
                    progress: current.visibility.map { min(max($0 / 30, 0), 1) }
                )
                DetailMetricCard(
                    systemImage: "gauge.with.dots.needle.33percent",
                    title: "气压",
                    value: settings.pressure(current.pressure),
                    detail: "海平面气压",
                    tint: .indigo
                )
                DetailMetricCard(
                    systemImage: "sunrise.fill",
                    title: "日照时长",
                    value: SunMath.durationText(dayLengthMinutes(for: current)),
                    detail: "日出 \(current.sunrise ?? "--") · 日落 \(current.sunset ?? "--")",
                    tint: .orange,
                    progress: dayLengthMinutes(for: current).map { min(Double($0) / max(maxDayLength, 1), 1) }
                )
            }
        }
        .cyCard()
        .padding(.horizontal, 16)
    }

    // MARK: - Helpers

    private var precipitationRangeText: String {
        guard let min = current.precipitationMin, let max = current.precipitationMax else { return "--" }
        let low = settings.precipitationUnit.value(min)
        let high = settings.precipitationUnit.value(max)
        return String(format: "%.1f–%.1f %@", low, high, settings.precipitationUnit.shortTitle)
    }

    private var precipitationProgress: Double? {
        guard let value = current.precipitationMax ?? current.precipitation, value > 0 else { return nil }
        return min(max(value / 50, 0), 1)
    }

    private var windDetail: String {
        let average = windText(speed: current.windSpeed, direction: current.windDirection)
        let maxText = windText(speed: current.windMaxSpeed, direction: current.windMaxDirection)
        if average == "--" { return "最大 \(maxText)" }
        return "平均 \(average) · 最大 \(maxText)"
    }

    private var aqiDetail: String {
        var parts: [String] = []
        if let max = current.aqiMax { parts.append("最高 \(Int(max.rounded()))") }
        if let min = current.aqiMin { parts.append("最低 \(Int(min.rounded()))") }
        if let pm25 = current.pm25 { parts.append("PM2.5 \(Int(pm25.rounded()))") }
        return parts.isEmpty ? "空气质量指数" : parts.joined(separator: " · ")
    }

    private var aqiTint: Color {
        Color.cyHex(CYFormat.aqiColorHex(current.aqi))
    }

    private var visibilityDetail: String {
        guard let visibility = current.visibility else { return "全天能见度" }
        if visibility >= 20 { return "视野开阔" }
        if visibility >= 10 { return "能见度良好" }
        if visibility >= 5 { return "能见度一般" }
        return "能见度较低"
    }

    private func comparisonText(for item: DailyPoint) -> String? {
        guard let index = days.firstIndex(where: { $0.id == item.id }), index > 0 else { return nil }
        let previous = days[index - 1]
        let diff = item.max - previous.max
        if abs(diff) < 0.5 { return "最高温与前一天持平" }
        let converted = abs(settings.temperatureUnit.convert(diff) - settings.temperatureUnit.convert(0))
        return "最高温较前一天\(diff > 0 ? "高" : "低") \(Int(converted.rounded()))°"
    }

    private func dayLengthMinutes(for item: DailyPoint) -> Int? {
        guard let rise = SunMath.minutes(from: item.sunrise),
              let set = SunMath.minutes(from: item.sunset) else { return nil }
        let length = set - rise
        return length > 0 ? length : nil
    }

    private func windText(speed: Double?, direction: Double?) -> String {
        guard let speed else { return "--" }
        let directionText = CYFormat.windDirection(direction)
        let speedText = settings.windSpeed(speed)
        return directionText.isEmpty ? speedText : "\(directionText) \(speedText)"
    }

    private func aqiText(_ value: Double?) -> String {
        guard let value else { return "--" }
        return "\(Int(value.rounded())) \(CYFormat.aqiLevel(value))"
    }
}