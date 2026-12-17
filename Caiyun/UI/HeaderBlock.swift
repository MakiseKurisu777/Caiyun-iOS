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

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: city?.isCurrent == true ? "location.fill" : "mappin.circle.fill")
                    .font(.caption.weight(.semibold))
                    .padding(.top, 2)
                VStack(alignment: .leading, spacing: 1) {
                    Text(city?.name ?? "当前位置")
                        .font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .accessibilityAddTraits(.isHeader)
                    if let address = city?.address?.trimmingCharacters(in: .whitespacesAndNewlines), !address.isEmpty {
                        Text(address)
                            .font(.caption2)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .foregroundStyle(CYTheme.tertiaryText)
                    }
                }
                Spacer(minLength: 4)
                if let today {
                    Text("最高 \(settings.temperature(today.max))  最低 \(settings.temperature(today.min))")
                        .font(.footnote)
                        .monospacedDigit()
                        .padding(.top, 2)
                }
            }
            .foregroundStyle(CYTheme.secondaryText)

            Button {
                showDetail = true
            } label: {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(settings.temperature(realtime?.temperature))
                            .font(.system(size: 86, weight: .thin, design: .rounded))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .contentTransition(.numericText())
                            .accessibilityLabel("当前温度 \(settings.temperature(realtime?.temperature)) \(settings.temperatureUnit.shortTitle)")
                        Text(SkyconStyle.name(realtime?.skycon))
                            .font(.title3.weight(.medium))
                        if let apparent = realtime?.apparentTemperature {
                            Text("体感 \(settings.temperature(apparent))")
                                .font(.subheadline)
                                .foregroundStyle(CYTheme.secondaryText)
                                .monospacedDigit()
                        }
                    }
                    Spacer(minLength: 0)
                    Image(systemName: SkyconStyle.symbol(realtime?.skycon))
                        .symbolRenderingMode(.hierarchical)
                        .font(.system(size: 78, weight: .regular))
                        .foregroundStyle(SkyconStyle.tint(realtime?.skycon))
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("轻点查看完整实况详情")

            if let keypoint = result.forecastKeypoint, !keypoint.isEmpty {
                Text(keypoint)
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(CYTheme.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            if visibleMetrics.isEmpty {
                Text("首页实况指标已全部隐藏，可在“设置 → 自定义天气卡片”中重新开启。")
                    .font(.footnote)
                    .foregroundStyle(CYTheme.secondaryText)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 10)], spacing: 10) {
                    ForEach(visibleMetrics) { metric in
                        Button {
                            showDetail = true
                        } label: {
                            metricTile(metric)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("轻点查看完整实况详情")
                    }
                }
            }

            Button {
                showDetail = true
            } label: {
                HStack(spacing: 4) {
                    Text("完整实况与今日详情")
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(CYTheme.accent)
                .padding(.vertical, 4)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .background(CYTheme.cardBackground, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.05), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.05), radius: 16, x: 0, y: 6)
        .sheet(isPresented: $showDetail) {
            RealtimeDetailView(cityName: city?.name, address: city?.address, realtime: realtime, daily: result.daily)
                .environmentObject(settings)
                .presentationDragIndicator(.visible)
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