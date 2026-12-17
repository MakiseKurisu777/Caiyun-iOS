import SwiftUI

struct MinutelyCard: View {
    let minutely: CYMinutely?
    let keypoint: String?

    private var series: [Double] {
        Array((minutely?.precipitation2H ?? []).prefix(120))
    }

    private var hasRain: Bool {
        series.contains { $0 > 0.001 }
    }

    /// 接口在无降水时可能把 AQI 建议同时填进 forecast_keypoint 与 minutely.description，
    /// 这里剔除与顶部关键句重复的内容，避免同一句话在首屏出现两次。
    private var summaryText: String? {
        let keypoint = keypoint?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let desc = minutely?.description?.trimmingCharacters(in: .whitespacesAndNewlines), !desc.isEmpty else {
            return nil
        }
        if desc == keypoint { return nil }
        return desc
    }

    private func probabilityLabel(_ index: Int) -> String {
        switch index {
        case 0: return "30 分钟内"
        case 1: return "1 小时内"
        case 2: return "1.5 小时内"
        default: return "2 小时内"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "未来 2 小时降水", systemImage: "cloud.rain")

            if let summaryText {
                Text(summaryText)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
            }

            if hasRain {
                MinutelyChart(values: series, tint: CYTheme.accent)
                    .frame(height: 92)
                HStack {
                    Text("现在")
                    Spacer()
                    Text("30 分")
                    Spacer()
                    Text("60 分")
                    Spacer()
                    Text("90 分")
                    Spacer()
                    Text("2 小时")
                }
                .font(.caption2)
                .foregroundStyle(CYTheme.secondaryText)
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text("未来两小时无降水")
                        .font(.subheadline)
                        .foregroundStyle(CYTheme.secondaryText)
                }
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .padding(.horizontal, 12)
                .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            if let probabilities = minutely?.probability, !probabilities.isEmpty {
                HStack(spacing: 8) {
                    ForEach(Array(probabilities.prefix(4).enumerated()), id: \.offset) { index, probability in
                        VStack(spacing: 2) {
                            Text(CYFormat.percent(probability))
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                            Text(probabilityLabel(index))
                                .font(.caption2)
                                .foregroundStyle(CYTheme.secondaryText)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
            }
        }
        .cyCard()
    }
}

struct MinutelyChart: View {
    let values: [Double]
    let tint: Color

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Path { path in
                    path.move(to: CGPoint(x: 0, y: geo.size.height))
                    path.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height))
                }
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)

                areaPath(size: geo.size)
                    .fill(
                        LinearGradient(
                            colors: [tint.opacity(0.30), tint.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                linePath(size: geo.size)
                    .stroke(tint, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            }
        }
        .accessibilityElement()
        .accessibilityLabel("未来两小时降水强度曲线")
    }

    private func peak() -> Double {
        max(values.max() ?? 0.1, 0.1)
    }

    private func point(index: Int, count: Int, size: CGSize, maxValue: Double) -> CGPoint {
        let denominator = CGFloat(max(count - 1, 1))
        let x = size.width * CGFloat(index) / denominator
        let ratio = CGFloat(min(max(values[index], 0), maxValue) / maxValue)
        let y = size.height - size.height * ratio
        return CGPoint(x: x, y: y)
    }

    private func linePath(size: CGSize) -> Path {
        var path = Path()
        guard !values.isEmpty else { return path }
        let maxValue = peak()
        for index in values.indices {
            let point = point(index: index, count: values.count, size: size, maxValue: maxValue)
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        return path
    }

    private func areaPath(size: CGSize) -> Path {
        var path = Path()
        guard !values.isEmpty else { return path }
        let maxValue = peak()
        path.move(to: CGPoint(x: 0, y: size.height))
        for index in values.indices {
            path.addLine(to: point(index: index, count: values.count, size: size, maxValue: maxValue))
        }
        path.addLine(to: CGPoint(x: size.width, y: size.height))
        path.closeSubpath()
        return path
    }
}