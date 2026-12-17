import SwiftUI

struct HeaderBlock: View {
    let city: SavedCity?
    let result: CYResult

    private var realtime: CYRealtime? { result.realtime }
    private var today: CYDailyTemperature? { result.daily?.temperature?.first }

    private var windSpeedText: String {
        guard let speed = realtime?.wind?.speed else { return "--" }
        return "\(Int(speed.rounded())) km/h"
    }

    private var windDirText: String {
        CYFormat.windDirection(realtime?.wind?.direction)
    }

    private var pressureText: String {
        guard let pressure = realtime?.pressure else { return "--" }
        return String(format: "%.0f hPa", pressure / 100.0)
    }

    private var visibilityText: String {
        guard let visibility = realtime?.visibility else { return "--" }
        if visibility >= 10 {
            return String(format: "%.0f km", visibility)
        }
        return String(format: "%.1f km", visibility)
    }

    private var uvText: String {
        if let desc = realtime?.lifeIndex?.ultraviolet?.desc, !desc.isEmpty {
            return desc
        }
        return "--"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 6) {
                Image(systemName: city?.isCurrent == true ? "location.fill" : "mappin.circle.fill")
                    .font(.caption.weight(.semibold))
                Text(city?.name ?? "当前位置")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 4)
                if let today {
                    Text("最高 \(CYFormat.temp(today.max))  最低 \(CYFormat.temp(today.min))")
                        .font(.footnote)
                        .monospacedDigit()
                }
            }
            .foregroundStyle(CYTheme.secondaryText)

            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(CYFormat.temp(realtime?.temperature))
                        .font(.system(size: 86, weight: .thin, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .contentTransition(.numericText())
                        .accessibilityLabel("当前温度 \(CYFormat.temp(realtime?.temperature))")
                    Text(SkyconStyle.name(realtime?.skycon))
                        .font(.title3.weight(.medium))
                    if let apparent = realtime?.apparentTemperature {
                        Text("体感 \(CYFormat.temp(apparent))")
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

            if let keypoint = result.forecastKeypoint, !keypoint.isEmpty {
                Text(keypoint)
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(CYTheme.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 10)], spacing: 10) {
                MetricTile(systemImage: "thermometer.medium", title: "体感", value: CYFormat.temp(realtime?.apparentTemperature))
                MetricTile(systemImage: "humidity.fill", title: "湿度", value: CYFormat.percent(realtime?.humidity))
                MetricTile(systemImage: "wind", title: "风速", value: windSpeedText, detail: windDirText)
                MetricTile(systemImage: "gauge.with.dots.needle.33percent", title: "气压", value: pressureText)
                MetricTile(systemImage: "eye.fill", title: "能见度", value: visibilityText)
                MetricTile(systemImage: "sun.max.fill", title: "紫外线", value: uvText)
            }
        }
        .padding(18)
        .background(CYTheme.cardBackground, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.05), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.05), radius: 16, x: 0, y: 6)
    }
}