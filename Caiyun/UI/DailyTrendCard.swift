import SwiftUI

struct DailyTrendCard: View {
    let daily: CYDaily?
    @EnvironmentObject private var settings: AppSettings
    @State private var selectedIndex: Int? = 0
    @State private var showAll = false

    private var allPoints: [DailyPoint] {
        daily?.dailyPoints(limit: 15) ?? []
    }

    private var points: [DailyPoint] {
        showAll ? allPoints : Array(allPoints.prefix(7))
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
            index += points.count > 9 ? 2 : 1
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
                    SectionTitle(title: showAll ? "15 天温度趋势" : "7 天温度趋势", systemImage: "chart.xyaxis.line")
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
                    bubbleText: { index in
                        guard index >= 0, index < points.count else { return "" }
                        let point = points[index]
                        return "\(point.label) \(point.shortDate)  高 \(settings.temperature(point.max)) 低 \(settings.temperature(point.min))"
                    },
                    selectedIndex: $selectedIndex
                )
                .frame(height: 215)

                HStack(spacing: 8) {
                    Text("单位 \(settings.temperatureUnit.shortTitle) · 按住曲线左右滑动")
                        .font(.caption2)
                        .foregroundStyle(CYTheme.tertiaryText)
                    Spacer(minLength: 4)
                    if allPoints.count > 7 {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                showAll.toggle()
                                if let index = selectedIndex, index >= (showAll ? allPoints.count : 7) {
                                    selectedIndex = max((showAll ? allPoints.count : 7) - 1, 0)
                                }
                            }
                        } label: {
                            HStack(spacing: 3) {
                                Text(showAll ? "收起至 7 天" : "展开 15 天")
                                Image(systemName: showAll ? "chevron.up" : "chevron.down")
                                    .font(.caption2.weight(.semibold))
                            }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(CYTheme.accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(CYTheme.accent.opacity(0.12), in: Capsule())
                            .contentShape(Capsule())
                        }
                        .buttonStyle(CardPressStyle(scale: 0.96))
                        .accessibilityLabel(showAll ? "收起至 7 天趋势" : "展开至 15 天趋势")
                    }
                }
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