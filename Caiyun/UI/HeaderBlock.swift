import SwiftUI

struct HeaderBlock: View {
    let city: SavedCity?
    let result: CYResult
    @EnvironmentObject private var settings: AppSettings
    @State private var showDetail = false

    private var realtime: CYRealtime? { result.realtime }
    private var today: CYDailyTemperature? { result.daily?.temperature?.first }

    private var visibleMetrics: [RealtimeMetric] {
        RealtimeMetric.allCases.filter { settings.visibleRealtimeMetrics.contains($0) }
    }

    private var windDirText: String {
        CYFormat.windDirection(realtime?.wind?.direction)
    }

    private var uvText: String {
        if let desc = realtime?.lifeIndex?.ultraviolet?.desc, !desc.isEmpty {
            return desc
        }
        return "--"
    }

    private var metricColumns: [GridItem] {
        let count = visibleMetrics.count
        let columns: Int
        if count <= 3 {
            columns = max(count, 1)
        } else if count == 4 {
            columns = 2
        } else {
            columns = 3
        }
        return Array(repeating: GridItem(.flexible(), spacing: 8), count: columns)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            topBar

            Button {
                showDetail = true
            } label: {
                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(settings.temperature(realtime?.temperature))
                            .font(.system(size: 56, weight: .thin, design: .rounded))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .contentTransition(.numericText())
                            .accessibilityLabel("当前温度 \(settings.temperature(realtime?.temperature)) \(settings.temperatureUnit.shortTitle)")
                        HStack(spacing: 6) {
                            Text(SkyconStyle.name(realtime?.skycon))
                                .font(.subheadline.weight(.semibold))
                            if let apparent = realtime?.apparentTemperature {
                                Text("体感 \(settings.temperature(apparent))")
                                    .font(.footnote)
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
                        size: 56
                    )
                    .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("轻点查看完整实况详情")

            if let keypoint = result.forecastKeypoint?.trimmingCharacters(in: .whitespacesAndNewlines), !keypoint.isEmpty {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(CYTheme.accent)
                        .padding(.top, 1)
                    Text(keypoint)
                        .font(.footnote.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(CYTheme.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityElement(children: .combine)
            }

            if visibleMetrics.isEmpty {
                Text("首页实况指标已全部隐藏，可在“设置 → 首页与卡片”中重新开启。")
                    .font(.caption)
                    .foregroundStyle(CYTheme.secondaryText)
            } else {
                LazyVGrid(columns: metricColumns, spacing: 8) {
                    ForEach(visibleMetrics) { metric in
                        Button {
                            showDetail = true
                        } label: {
                            metricTile(metric)
                        }
                        .buttonStyle(CardPressStyle(scale: 0.97))
                        .accessibilityHint("轻点查看完整实况详情")
                    }
                }
            }
        }
        .cyCard(padding: 14)
        .sheet(isPresented: $showDetail) {
            RealtimeDetailView(
                cityName: city?.name,
                address: city?.address,
                realtime: realtime,
                daily: result.daily,
                hourly: result.hourly
            )
            .environmentObject(settings)
            .presentationDragIndicator(.visible)
        }
    }

    private var topBar: some View {
        HStack(alignment: .center, spacing: 6) {
            Image(systemName: city?.isCurrent == true ? "location.fill" : "mappin.circle.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(CYTheme.accent)
            VStack(alignment: .leading, spacing: 1) {
                Text(city?.name ?? "当前位置")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .accessibilityAddTraits(.isHeader)
                if let address = city?.address?.trimmingCharacters(in: .whitespacesAndNewlines), !address.isEmpty {
                    Text(address)
                        .font(.caption2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .foregroundStyle(CYTheme.tertiaryText)
                }
            }
            Spacer(minLength: 4)
            if let today {
                Button {
                    showDetail = true
                } label: {
                    HStack(spacing: 4) {
                        VStack(alignment: .trailing, spacing: 1) {
                            Text("最高 \(settings.temperature(today.max))")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(.primary)
                            Text("最低 \(settings.temperature(today.min))")
                                .font(.caption)
                                .foregroundStyle(CYTheme.secondaryText)
                        }
                        .monospacedDigit()
                        .lineLimit(1)
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(CYTheme.tertiaryText)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("最高 \(settings.temperature(today.max))，最低 \(settings.temperature(today.min))，查看今日详情")
            }
        }
    }

    @ViewBuilder
    private func metricTile(_ metric: RealtimeMetric) -> some View {
        switch metric {
        case .feelsLike:
            MetricTile(systemImage: "thermometer.medium", title: "体感", value: settings.temperature(realtime?.apparentTemperature))
        case .humidity:
            MetricTile(systemImage: "humidity.fill", title: "湿度", value: CYFormat.percent(realtime?.humidity))
        case .wind:
            MetricTile(systemImage: "wind", title: "风速", value: settings.windSpeed(realtime?.wind?.speed), detail: windDirText)
        case .pressure:
            MetricTile(systemImage: "gauge.with.dots.needle.33percent", title: "气压", value: settings.pressure(realtime?.pressure))
        case .visibility:
            MetricTile(systemImage: "eye.fill", title: "能见度", value: settings.visibility(realtime?.visibility))
        case .uv:
            MetricTile(systemImage: "sun.max.fill", title: "紫外线", value: uvText)
        case .cloudrate:
            MetricTile(systemImage: "cloud.fill", title: "云量", value: CYFormat.percent(realtime?.cloudrate))
        case .precipitation:
            MetricTile(
                systemImage: "drop.fill",
                title: "降水强度",
                value: settings.precipitationIntensity(realtime?.precipitation?.local?.intensity),
                detail: precipitationDetailText
            )
        }
    }

    private var precipitationDetailText: String {
        guard let nearest = realtime?.precipitation?.nearest else { return "" }
        if let distance = nearest.distance, let intensity = nearest.intensity {
            return "最近 \(settings.visibility(distance)) · \(settings.precipitationIntensity(intensity))"
        }
        return ""
    }
}