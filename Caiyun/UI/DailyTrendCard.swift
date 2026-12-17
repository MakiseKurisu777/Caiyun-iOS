import SwiftUI

struct DailyTrendCard: View {
    let daily: CYDaily?
    @EnvironmentObject private var settings: AppSettings
    @State private var selectedIndex: Int? = nil

    private var points: [DailyPoint] {
        daily?.dailyPoints(limit: 15) ?? []
    }

    private var highs: [Double] {
        points.map { settings.temperatureNumber($0.max) }
    }

    private var lows: [Double] {
        points.map { settings.temperatureNumber($0.min) }
    }

    private var chartLabels: [ChartLabel] {
        guard !points.isEmpty else { return [] }
        var result: [ChartLabel] = []
        var index = 0
        while index < points.count {
            result.append(ChartLabel(index: index, text: points[index].shortDate))
            index += 2
        }
        return result
    }

    private var selectedPoint: DailyPoint? {
        guard !points.isEmpty else { return nil }
        if let selectedIndex, selectedIndex >= 0, selectedIndex < points.count {
            return points[selectedIndex]
        }
        return points.first
    }

    var body: some View {
        if !points.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    SectionTitle(title: "15 天温度趋势", systemImage: "chart.xyaxis.line")
                    Spacer()
                    legend(color: Color(red: 0.99, green: 0.62, blue: 0.18), text: "最高")
                    legend(color: Color(red: 0.29, green: 0.56, blue: 0.98), text: "最低")
                }

                if let point = selectedPoint {
                    HStack(spacing: 6) {
                        Text("\(point.label) \(point.shortDate)")
                            .font(.subheadline.weight(.medium))
                        Spacer(minLength: 4)
                        Text("最高 \(settings.temperature(point.max))")
                            .foregroundStyle(Color(red: 0.9, green: 0.5, blue: 0.1))
                        Text("·")
                            .foregroundStyle(CYTheme.tertiaryText)
                        Text("最低 \(settings.temperature(point.min))")
                            .foregroundStyle(Color(red: 0.22, green: 0.48, blue: 0.9))
                    }
                    .font(.footnote)
                    .monospacedDigit()
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                DailyTrendChart(
                    highs: highs,
                    lows: lows,
                    labels: chartLabels,
                    valueFormatter: { "\(Int($0.rounded()))°" },
                    selectedIndex: $selectedIndex
                )
                .frame(height: 205)

                Text("单位 \(settings.temperatureUnit.shortTitle) · 在曲线上拖动查看任意一天")
                    .font(.caption2)
                    .foregroundStyle(CYTheme.tertiaryText)
            }
            .cyCard()
        }
    }

    private func legend(color: Color, text: String) -> some View {
        HStack(spacing: 3) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(text)
                .font(.caption2)
                .foregroundStyle(CYTheme.secondaryText)
        }
    }
}