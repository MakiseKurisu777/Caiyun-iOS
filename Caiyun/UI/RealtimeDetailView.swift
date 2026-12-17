import SwiftUI
import Foundation

struct RealtimeDetailView: View {
    let cityName: String?
    let address: String?
    let realtime: CYRealtime?
    let daily: CYDaily?

    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    private var today: CYDailyTemperature? { daily?.temperature?.first }
    private var todayPoint: DailyPoint? { daily?.dailyPoints(limit: 15).first }

    /// 适合两列网格展示的短数值指标。
    private var numericRows: [(String, String)] {
        guard let realtime else { return [] }
        var rows: [(String, String)] = []
        rows.append(("当前温度", settings.temperature(realtime.temperature)))
        rows.append(("体感温度", settings.temperature(realtime.apparentTemperature)))
        rows.append(("露点温度", settings.temperature(dewPoint(realtime))))
        rows.append(("天气现象", SkyconStyle.name(realtime.skycon)))
        rows.append(("相对湿度", CYFormat.percent(realtime.humidity)))
        rows.append(("云量", CYFormat.percent(realtime.cloudrate)))
        let direction = CYFormat.windDirection(realtime.wind?.direction)
        let speed = settings.windSpeed(realtime.wind?.speed)
        rows.append(("风速", direction.isEmpty ? speed : "\(direction) \(speed)"))
        rows.append(("气压", settings.pressure(realtime.pressure)))
        rows.append(("能见度", settings.visibility(realtime.visibility)))
        rows.append(("本地降水强度", settings.precipitationIntensity(realtime.precipitation?.local?.intensity)))
        if let nearest = realtime.precipitation?.nearest {
            let distance = settings.visibility(nearest.distance)
            let intensity = settings.precipitationIntensity(nearest.intensity)
            rows.append(("最近降水", "\(distance) · \(intensity)"))
        }
        if let radiation = realtime.dswrf {
            rows.append(("短波辐射", String(format: "%.0f W/m²", radiation)))
        }
        if let aqi = realtime.airQuality?.aqi?.chn {
            rows.append(("空气质量", "AQI \(Int(aqi.rounded())) \(CYFormat.aqiLevel(aqi))"))
        }
        return rows
    }

    /// 可能为整句描述的指标，单独占满整行避免被截断。
    private var textRows: [(String, String)] {
        guard let realtime else { return [] }
        var rows: [(String, String)] = []
        if let uv = trimmed(realtime.lifeIndex?.ultraviolet?.desc) {
            rows.append(("紫外线", uv))
        }
        if let comfort = trimmed(realtime.lifeIndex?.comfort?.desc) {
            rows.append(("舒适度", comfort))
        }
        return rows
    }

    private func trimmed(_ text: String?) -> String? {
        guard let text else { return nil }
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    /// 由温度与相对湿度用 Magnus 公式估算露点温度。
    private func dewPoint(_ realtime: CYRealtime) -> Double? {
        guard let temperature = realtime.temperature,
              let humidity = realtime.humidity,
              humidity > 0 else { return nil }
        let a = 17.625
        let b = 243.04
        let gamma = log(humidity) + a * temperature / (b + temperature)
        let value = b * gamma / (a - gamma)
        return value.isFinite ? value : nil
    }

    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    heroCard
                    metricsCard
                    if let todayPoint {
                        todayCard(todayPoint)
                    }
                    Text("实况数据来自彩云天气，各项单位可在设置中调整。")
                        .font(.caption2)
                        .foregroundStyle(CYTheme.tertiaryText)
                        .padding(.vertical, 4)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(CYTheme.pageBackground.ignoresSafeArea())
            .navigationTitle(cityName.map { "\($0) · 实况详情" } ?? "实况详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(settings.temperature(realtime?.temperature))
                        .font(.system(size: 54, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    Text(SkyconStyle.name(realtime?.skycon))
                        .font(.headline)
                    if let apparent = realtime?.apparentTemperature {
                        Text("体感 \(settings.temperature(apparent))")
                            .font(.subheadline)
                            .foregroundStyle(CYTheme.secondaryText)
                            .monospacedDigit()
                    }
                }
                Spacer(minLength: 8)
                Image(systemName: SkyconStyle.symbol(realtime?.skycon))
                    .symbolRenderingMode(.hierarchical)
                    .font(.system(size: 60, weight: .regular))
                    .foregroundStyle(SkyconStyle.tint(realtime?.skycon))
                    .accessibilityHidden(true)
            }
            if let address, !address.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Label(address, systemImage: "mappin.and.ellipse")
                    .font(.caption)
                    .foregroundStyle(CYTheme.secondaryText)
                    .lineLimit(2)
            }
            if let today {
                HStack(spacing: 8) {
                    Label("最高 \(settings.temperature(today.max))", systemImage: "arrow.up")
                    Label("最低 \(settings.temperature(today.min))", systemImage: "arrow.down")
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(CYTheme.secondaryText)
                .monospacedDigit()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cyCard()
    }

    private var metricsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "全部实况指标", systemImage: "thermometer.sun")
            if numericRows.isEmpty && textRows.isEmpty {
                Text("暂无实况数据")
                    .font(.subheadline)
                    .foregroundStyle(CYTheme.secondaryText)
            } else {
                if !numericRows.isEmpty {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                        ForEach(Array(numericRows.enumerated()), id: \.offset) { _, row in
                            SmallInfoCell(title: row.0, value: row.1)
                        }
                    }
                }
                ForEach(Array(textRows.enumerated()), id: \.offset) { _, row in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(row.0)
                            .font(.caption2)
                            .foregroundStyle(CYTheme.secondaryText)
                        Text(row.1)
                            .font(.subheadline.weight(.medium))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .cyCard()
    }

    private func todayCard(_ point: DailyPoint) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "今日详情", systemImage: "calendar")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                SmallInfoCell(title: "最高温", value: settings.temperature(point.max))
                SmallInfoCell(title: "最低温", value: settings.temperature(point.min))
                SmallInfoCell(title: "平均降水", value: settings.precipitation(point.precipitation))
                SmallInfoCell(title: "湿度", value: CYFormat.percent(point.humidity))
                SmallInfoCell(title: "最大风", value: windText(speed: point.windMaxSpeed, direction: point.windMaxDirection))
                SmallInfoCell(title: "空气质量", value: point.aqi.map { "\(Int($0.rounded())) \(CYFormat.aqiLevel($0))" } ?? "--")
                SmallInfoCell(title: "日出", value: point.sunrise ?? "--")
                SmallInfoCell(title: "日落", value: point.sunset ?? "--")
            }
        }
        .cyCard()
    }

    private func windText(speed: Double?, direction: Double?) -> String {
        guard let speed else { return "--" }
        let directionText = CYFormat.windDirection(direction)
        let speedText = settings.windSpeed(speed)
        return directionText.isEmpty ? speedText : "\(directionText) \(speedText)"
    }
}