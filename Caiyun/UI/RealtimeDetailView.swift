import SwiftUI
import Foundation

struct RealtimeDetailView: View {
    let cityName: String?
    let address: String?
    let realtime: CYRealtime?
    let daily: CYDaily?
    var hourly: CYHourly? = nil

    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss

    private var today: CYDailyTemperature? { daily?.temperature?.first }
    private var todayPoint: DailyPoint? { daily?.dailyPoints(limit: 15).first }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    heroCard
                    primaryMetricsCard
                    if let aqi = realtime?.airQuality, let chn = aqi.aqi?.chn {
                        airQualityCard(aqi, chn: chn)
                    }
                    secondaryMetricsCard
                    if let comfort = trimmed(realtime?.lifeIndex?.comfort?.desc) {
                        comfortCard(comfort)
                    }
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

    // MARK: - Hero

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(cityName ?? "当前位置")
                        .font(.headline.weight(.semibold))
                    if let address = trimmed(address) {
                        Label(address, systemImage: "mappin.and.ellipse")
                            .font(.caption2)
                            .foregroundStyle(CYTheme.secondaryText)
                            .lineLimit(2)
                    }
                }
                Spacer(minLength: 4)
                if let today {
                    VStack(alignment: .trailing, spacing: 1) {
                        Text("最高 \(settings.temperature(today.max))")
                            .font(.footnote.weight(.medium))
                        Text("最低 \(settings.temperature(today.min))")
                            .font(.caption)
                            .foregroundStyle(CYTheme.secondaryText)
                    }
                    .monospacedDigit()
                }
            }

            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(settings.temperature(realtime?.temperature))
                        .font(.system(size: 68, weight: .thin, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)
                    HStack(spacing: 8) {
                        Text(SkyconStyle.name(realtime?.skycon))
                            .font(.title3.weight(.semibold))
                        if let apparent = realtime?.apparentTemperature {
                            Text("体感 \(settings.temperature(apparent))")
                                .font(.subheadline)
                                .foregroundStyle(CYTheme.secondaryText)
                                .monospacedDigit()
                        }
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                }
                Spacer(minLength: 0)
                WeatherIcon(
                    code: realtime?.skycon,
                    isNight: SkyconStyle.isNightNow(),
                    size: 70
                )
                .accessibilityHidden(true)
            }

            if let today, let max = today.max, let min = today.min,
               let current = realtime?.temperature, max > min {
                temperatureRangeBar(current: current, min: min, max: max)
            }
        }
        .cyCard()
    }

    private func temperatureRangeBar(current: Double, min minTemp: Double, max maxTemp: Double) -> some View {
        let ratio = CGFloat(min(max((current - minTemp) / (maxTemp - minTemp), 0), 1))
        return VStack(spacing: 5) {
            GeometryReader { geo in
                let dotSize: CGFloat = 14
                let travel = max(geo.size.width - dotSize, 1)
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color.blue.opacity(0.55), Color.orange.opacity(0.8)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(height: 6)
                        .frame(maxHeight: .infinity)
                    Circle()
                        .fill(CYTheme.cardBackground)
                        .frame(width: dotSize, height: dotSize)
                        .overlay(Circle().strokeBorder(CYTheme.accent, lineWidth: 3))
                        .shadow(color: .black.opacity(0.12), radius: 3, x: 0, y: 1)
                        .offset(x: travel * ratio)
                }
            }
            .frame(height: 16)

            HStack {
                Text("最低 \(settings.temperature(minTemp))")
                Spacer()
                Text("当前 \(settings.temperature(current))")
                    .foregroundStyle(CYTheme.accent)
                    .fontWeight(.semibold)
                Spacer()
                Text("最高 \(settings.temperature(maxTemp))")
            }
            .font(.caption2)
            .foregroundStyle(CYTheme.secondaryText)
            .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("今日温度范围，最低 \(settings.temperature(minTemp))，最高 \(settings.temperature(maxTemp))，当前 \(settings.temperature(current))")
    }

    // MARK: - 主要指标

    private var primaryMetricsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "主要实况", systemImage: "thermometer.sun")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                DetailMetricCard(
                    systemImage: "thermometer.medium",
                    title: "体感温度",
                    value: settings.temperature(realtime?.apparentTemperature),
                    detail: feelsLikeDetail,
                    tint: .orange
                )
                DetailMetricCard(
                    systemImage: "humidity.fill",
                    title: "相对湿度",
                    value: CYFormat.percent(realtime?.humidity),
                    detail: humidityDetail,
                    tint: .blue,
                    progress: humidityProgress
                )
                DetailMetricCard(
                    systemImage: "wind",
                    title: "风速风向",
                    value: settings.windSpeed(realtime?.wind?.speed),
                    detail: windDetail,
                    tint: Color(red: 0.20, green: 0.68, blue: 0.66),
                    progress: windProgress
                )
                DetailMetricCard(
                    systemImage: "gauge.with.dots.needle.33percent",
                    title: "气压",
                    value: settings.pressure(realtime?.pressure),
                    detail: pressureTrendText ?? "当前海平面气压",
                    tint: .indigo
                )
                DetailMetricCard(
                    systemImage: "eye.fill",
                    title: "能见度",
                    value: settings.visibility(realtime?.visibility),
                    detail: visibilityDetail,
                    tint: .cyan,
                    progress: visibilityProgress
                )
                DetailMetricCard(
                    systemImage: "sun.max.fill",
                    title: "紫外线",
                    value: uvIndexText,
                    detail: trimmed(realtime?.lifeIndex?.ultraviolet?.desc) ?? "当前紫外线强度",
                    tint: .yellow
                )
            }
        }
        .cyCard()
    }

    private var feelsLikeDetail: String {
        if let dew = dewPoint(realtime) {
            return "露点 \(settings.temperature(dew))"
        }
        return "体感温度"
    }

    private var humidityDetail: String {
        if let dew = dewPoint(realtime) {
            return "露点 \(settings.temperature(dew))"
        }
        return "相对湿度"
    }

    private var humidityProgress: Double? {
        guard let humidity = realtime?.humidity else { return nil }
        return min(max(humidity / 100, 0), 1)
    }

    private var windDetail: String {
        let direction = CYFormat.windDirection(realtime?.wind?.direction)
        return direction.isEmpty ? "风速" : direction
    }

    private var windProgress: Double? {
        guard let speed = realtime?.wind?.speed else { return nil }
        return min(max(speed / 60, 0), 1)
    }

    private var visibilityDetail: String {
        guard let visibility = realtime?.visibility else { return "能见度" }
        if visibility >= 20 { return "视野开阔" }
        if visibility >= 10 { return "能见度良好" }
        if visibility >= 5 { return "能见度一般" }
        return "能见度较低"
    }

    private var visibilityProgress: Double? {
        guard let visibility = realtime?.visibility else { return nil }
        return min(max(visibility / 30, 0), 1)
    }

    private var uvIndexText: String {
        if let value = realtime?.lifeIndex?.ultraviolet?.index?.value, !value.isEmpty {
            return value
        }
        return "—"
    }

    private var pressureTrendText: String? {
        guard let points = hourly?.hourlyPoints, points.count >= 4,
              let now = points.first?.pressure, let later = points[3].pressure else { return nil }
        let delta = later - now
        guard delta.isFinite else { return nil }
        if abs(delta) < 50 { return "未来 3 小时基本平稳" }
        return "未来 3 小时\(delta > 0 ? "上升" : "下降") \(settings.pressure(abs(delta)))"
    }

    // MARK: - 空气质量

    private func airQualityCard(_ air: CYAirQuality, chn: Double) -> some View {
        let tint = Color.cyHex(CYFormat.aqiColorHex(chn))
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionTitle(title: "空气质量", systemImage: "aqi.medium")
                Spacer()
                Text("中国标准 AQI")
                    .font(.caption2)
                    .foregroundStyle(CYTheme.tertiaryText)
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(Int(chn.rounded()))")
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(tint)
                Text(CYFormat.aqiLevel(chn))
                    .font(.title3.weight(.semibold))
                Spacer(minLength: 0)
            }

            ValueBar(value: min(max(chn / 300, 0), 1), tint: tint)

            if let desc = trimmed(air.description?.chn) {
                Text(desc)
                    .font(.footnote)
                    .foregroundStyle(CYTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 6) {
                pollutantChip("PM2.5", air.pm25)
                pollutantChip("PM10", air.pm10)
                pollutantChip("O₃", air.o3)
                Spacer(minLength: 0)
            }
        }
        .cyCard()
    }

    private func pollutantChip(_ title: String, _ value: Double?) -> some View {
        HStack(spacing: 3) {
            Text(title)
                .foregroundStyle(CYTheme.secondaryText)
            Text(value.map { "\(Int($0.rounded()))" } ?? "--")
                .foregroundStyle(.primary)
                .fontWeight(.semibold)
                .monospacedDigit()
        }
        .font(.caption2)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(CYTheme.tileBackground, in: Capsule())
        .accessibilityElement(children: .combine)
    }

    // MARK: - 更多实况

    private var secondaryMetricsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "降水与天空", systemImage: "cloud.sun")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                MetricTile(
                    systemImage: "drop.fill",
                    title: "降水强度",
                    value: settings.precipitationIntensity(realtime?.precipitation?.local?.intensity)
                )
                if let nearest = realtime?.precipitation?.nearest {
                    MetricTile(
                        systemImage: "location.fill",
                        title: "最近降水",
                        value: settings.visibility(nearest.distance),
                        detail: settings.precipitationIntensity(nearest.intensity)
                    )
                }
                MetricTile(
                    systemImage: "cloud.fill",
                    title: "云量",
                    value: CYFormat.percent(realtime?.cloudrate)
                )
                MetricTile(
                    systemImage: "thermometer.low",
                    title: "露点温度",
                    value: settings.temperature(dewPoint(realtime))
                )
                if let radiation = realtime?.dswrf {
                    MetricTile(
                        systemImage: "sun.max.fill",
                        title: "短波辐射",
                        value: String(format: "%.0f W/m²", radiation)
                    )
                }
                if let aqiUsa = realtime?.airQuality?.aqi?.usa {
                    MetricTile(
                        systemImage: "aqi.medium",
                        title: "美国标准 AQI",
                        value: "\(Int(aqiUsa.rounded()))",
                        detail: CYFormat.aqiLevel(aqiUsa)
                    )
                }
            }
        }
        .cyCard()
    }

    private func comfortCard(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            IconBadge(systemImage: "face.smiling", tint: .green, size: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text("舒适度")
                    .font(.caption.weight(.medium))
                Text(text)
                    .font(.footnote)
                    .foregroundStyle(CYTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .cyCard()
    }

    // MARK: - 今日概览

    private func todayCard(_ point: DailyPoint) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "今日概览", systemImage: "calendar")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                MetricTile(
                    systemImage: "drop.fill",
                    title: "平均降水",
                    value: settings.precipitation(point.precipitation)
                )
                MetricTile(
                    systemImage: "humidity.fill",
                    title: "湿度",
                    value: CYFormat.percent(point.humidity)
                )
                MetricTile(
                    systemImage: "wind",
                    title: "最大风",
                    value: windText(speed: point.windMaxSpeed, direction: point.windMaxDirection)
                )
                MetricTile(
                    systemImage: "aqi.medium",
                    title: "空气质量",
                    value: point.aqi.map { "\(Int($0.rounded()))" } ?? "--",
                    detail: point.aqi.map { CYFormat.aqiLevel($0) } ?? ""
                )
            }
            HStack(spacing: 12) {
                Label("日出 \(point.sunrise ?? "--")", systemImage: "sunrise.fill")
                    .foregroundStyle(.orange)
                Spacer(minLength: 4)
                Label("日落 \(point.sunset ?? "--")", systemImage: "sunset.fill")
                    .foregroundStyle(.indigo)
            }
            .font(.caption.weight(.medium))
            .monospacedDigit()
            .padding(.horizontal, 4)
            .padding(.top, 2)
        }
        .cyCard()
    }

    // MARK: - Helpers

    private func trimmed(_ text: String?) -> String? {
        guard let text else { return nil }
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    /// 由温度与相对湿度用 Magnus 公式估算露点温度。
    private func dewPoint(_ realtime: CYRealtime?) -> Double? {
        guard let realtime,
              let temperature = realtime.temperature,
              let humidity = realtime.humidity,
              humidity > 0 else { return nil }
        let a = 17.625
        let b = 243.04
        let gamma = log(humidity) + a * temperature / (b + temperature)
        let value = b * gamma / (a - gamma)
        return value.isFinite ? value : nil
    }

    private func windText(speed: Double?, direction: Double?) -> String {
        guard let speed else { return "--" }
        let directionText = CYFormat.windDirection(direction)
        let speedText = settings.windSpeed(speed)
        return directionText.isEmpty ? speedText : "\(directionText) \(speedText)"
    }
}