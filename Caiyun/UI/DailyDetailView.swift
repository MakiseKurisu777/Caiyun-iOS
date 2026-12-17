import SwiftUI

struct DailyDetailView: View {
    let day: DailyPoint
    let daily: CYDaily?
    let cityName: String?

    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    heroCard
                    detailCard
                    Text("逐日预报数据来自彩云天气，单位可在设置中调整。")
                        .font(.caption2)
                        .foregroundStyle(CYTheme.tertiaryText)
                        .padding(.vertical, 4)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(CYTheme.pageBackground.ignoresSafeArea())
            .navigationTitle(cityName.map { "\($0) · \(day.label)" } ?? "\(day.label)详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(day.label) \(day.shortDate)")
                        .font(.headline)
                    Text(SkyconStyle.name(day.skycon))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(CYTheme.secondaryText)
                }
                Spacer(minLength: 8)
                Image(systemName: SkyconStyle.symbol(day.skycon))
                    .symbolRenderingMode(.hierarchical)
                    .font(.system(size: 48, weight: .regular))
                    .foregroundStyle(SkyconStyle.tint(day.skycon))
                    .accessibilityHidden(true)
            }

            HStack(alignment: .firstTextBaseline, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("最高")
                        .font(.caption)
                        .foregroundStyle(CYTheme.secondaryText)
                    Text(settings.temperature(day.max))
                        .font(.system(size: 46, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("最低")
                        .font(.caption)
                        .foregroundStyle(CYTheme.secondaryText)
                    Text(settings.temperature(day.min))
                        .font(.system(size: 32, weight: .medium, design: .rounded))
                        .foregroundStyle(CYTheme.secondaryText)
                        .monospacedDigit()
                }
                Spacer(minLength: 0)
            }

            if let sunrise = day.sunrise, let sunset = day.sunset {
                HStack(spacing: 8) {
                    Label("日出 \(sunrise)", systemImage: "sunrise.fill")
                    Spacer()
                    Label("日落 \(sunset)", systemImage: "sunset.fill")
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(CYTheme.secondaryText)
            }
        }
        .cyCard()
    }

    private var detailCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "当日详情", systemImage: "list.bullet.rectangle")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                SmallInfoCell(title: "最高温", value: settings.temperature(day.max))
                SmallInfoCell(title: "最低温", value: settings.temperature(day.min))
                SmallInfoCell(title: "平均降水量", value: settings.precipitation(day.precipitation))
                SmallInfoCell(title: "降水范围", value: precipitationRangeText)
                SmallInfoCell(title: "湿度", value: CYFormat.percent(day.humidity))
                SmallInfoCell(title: "云量", value: CYFormat.percent(day.cloudrate))
                SmallInfoCell(title: "平均风", value: windText(speed: day.windSpeed, direction: day.windDirection))
                SmallInfoCell(title: "最大风", value: windText(speed: day.windMaxSpeed, direction: day.windMaxDirection))
                SmallInfoCell(title: "气压", value: settings.pressure(day.pressure))
                SmallInfoCell(title: "能见度", value: settings.visibility(day.visibility))
                SmallInfoCell(title: "空气质量", value: aqiText(day.aqi))
                SmallInfoCell(title: "AQI 最高", value: day.aqiMax.map { "\(Int($0.rounded()))" } ?? "--")
                SmallInfoCell(title: "AQI 最低", value: day.aqiMin.map { "\(Int($0.rounded()))" } ?? "--")
                SmallInfoCell(title: "PM2.5", value: day.pm25.map { "\(Int($0.rounded())) μg/m³" } ?? "--")
                SmallInfoCell(title: "日出", value: day.sunrise ?? "--")
                SmallInfoCell(title: "日落", value: day.sunset ?? "--")
            }
        }
        .cyCard()
    }

    private var precipitationRangeText: String {
        guard let min = day.precipitationMin, let max = day.precipitationMax else { return "--" }
        let low = settings.precipitationUnit.value(min)
        let high = settings.precipitationUnit.value(max)
        return String(format: "%.1f–%.1f %@", low, high, settings.precipitationUnit.shortTitle)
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