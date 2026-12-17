import SwiftUI

struct DailyTrendCard: View {
    let daily: CYDaily?
    @EnvironmentObject private var settings: AppSettings
    @State private var selectedIndex: Int? = 0
    @State private var showAll = false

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
        let step = showAll ? 2 : 1
        return stride(from: 0, to: points.count, by: step).map { index in
            ChartLabel(index: index, text: points[index].shortDate)
        }
    }

    var body: some View {
        if !points.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    SectionTitle(title: showAll ? "15 天温度趋势" : "7 天温度趋势", systemImage: "chart.xyaxis.line")
                    Spacer()
                    legend(color: Color(red: 0.99, green: 0.62, blue: 0.18), text: "最高")
                    legend(color: Color(red: 0.29, green: 0.56, blue: 0.98), text: "最低")
                }

                ScrollableTrendChart(
                    values: highs,
                    secondaryValues: lows,
                    labels: chartLabels,
                    tint: Color(red: 0.99, green: 0.62, blue: 0.18),
                    secondaryTint: Color(red: 0.29, green: 0.56, blue: 0.98),
                    visibleCount: showAll ? 15 : 7,
                    axisWidth: 34,
                    valueFormatter: { "\(Int($0.rounded()))°" },
                    showsBubble: true,
                    bubbleTitle: { index in
                        guard index >= 0, index < points.count else { return "" }
                        let point = points[index]
                        return "\(point.label) \(point.shortDate) 高 \(settings.temperature(point.max)) 低 \(settings.temperature(point.min))"
                    },
                    initialIndex: selectedIndex,
                    selectedIndex: $selectedIndex
                )
                .id(showAll)
                .frame(height: 215)

                HStack(spacing: 8) {
                    Text("单位 \(settings.temperatureUnit.shortTitle) · 左右滑动查看更多日期")
                        .font(.caption2)
                        .foregroundStyle(CYTheme.tertiaryText)
                    Spacer(minLength: 4)
                    if points.count > 7 {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                showAll.toggle()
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
