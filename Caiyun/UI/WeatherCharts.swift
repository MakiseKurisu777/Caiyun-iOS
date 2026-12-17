import SwiftUI

struct ChartLabel: Identifiable, Equatable {
    let index: Int
    let text: String
    var id: Int { index }
}

enum ChartMath {
    /// 将数值序列映射到矩形内的坐标点。
    static func points(values: [Double], in rect: CGRect, minValue: Double, maxValue: Double) -> [CGPoint] {
        guard !values.isEmpty else { return [] }
        let span = max(maxValue - minValue, 0.0001)
        let denominator = max(values.count - 1, 1)
        return values.enumerated().map { index, value in
            let x = rect.minX + rect.width * CGFloat(index) / CGFloat(denominator)
            let ratio = CGFloat((value - minValue) / span)
            let y = rect.maxY - rect.height * min(max(ratio, 0), 1)
            return CGPoint(x: x, y: y)
        }
    }

    static func niceRange(_ values: [Double], padding: Double = 0.16) -> (min: Double, max: Double) {
        guard let low = values.min(), let high = values.max() else { return (0, 1) }
        if abs(high - low) < 0.0001 {
            let delta = max(abs(high) * 0.1, 1)
            return (low - delta, high + delta)
        }
        let pad = (high - low) * padding
        return (low - pad, high + pad)
    }

    /// Catmull-Rom 样条转三次贝塞尔，得到平滑曲线。
    static func smoothPath(_ points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        guard points.count > 1 else { return path }
        for index in 0..<(points.count - 1) {
            let p0 = points[max(index - 1, 0)]
            let p1 = points[index]
            let p2 = points[index + 1]
            let p3 = points[min(index + 2, points.count - 1)]
            let control1 = CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6)
            let control2 = CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6)
            path.addCurve(to: p2, control1: control1, control2: control2)
        }
        return path
    }

    static func areaPath(_ points: [CGPoint], baseline: CGFloat) -> Path {
        var path = Path()
        guard let first = points.first, let last = points.last else { return path }
        path.move(to: CGPoint(x: first.x, y: baseline))
        path.addLine(to: first)
        path.addPath(smoothPath(points))
        path.addLine(to: CGPoint(x: last.x, y: baseline))
        path.closeSubpath()
        return path
    }

    static func bandPath(_ upper: [CGPoint], lower: [CGPoint]) -> Path {
        var path = Path()
        guard let first = upper.first, let last = upper.last, !lower.isEmpty else { return path }
        path.move(to: first)
        for point in upper.dropFirst() { path.addLine(to: point) }
        path.addLine(to: CGPoint(x: last.x, y: lower[lower.count - 1].y))
        for point in lower.reversed() { path.addLine(to: point) }
        path.closeSubpath()
        return path
    }
}

private func clampX(_ x: CGFloat, width: CGFloat, margin: CGFloat = 20) -> CGFloat {
    min(max(x, margin), max(margin, width - margin))
}

/// 卡片内嵌的轻量曲线图：平滑曲线 + 渐变面积 + 最高/最低值标注 + 可选横轴标签。
struct MiniCurveChart: View {
    let values: [Double]
    var labels: [ChartLabel] = []
    var tint: Color = CYTheme.accent
    var valueFormatter: ((Double) -> String)? = nil
    var showsExtremeLabels: Bool = true
    var chartHeight: CGFloat = 86

    private var range: (min: Double, max: Double) {
        ChartMath.niceRange(values)
    }

    var body: some View {
        VStack(spacing: 4) {
            GeometryReader { geo in
                let size = geo.size
                let topInset: CGFloat = showsExtremeLabels ? 16 : 6
                let bottomInset: CGFloat = showsExtremeLabels ? 16 : 6
                let rect = CGRect(
                    x: 2,
                    y: topInset,
                    width: max(size.width - 4, 1),
                    height: max(size.height - topInset - bottomInset, 1)
                )
                let points = ChartMath.points(values: values, in: rect, minValue: range.min, maxValue: range.max)
                let formatter = valueFormatter ?? { String(format: "%.0f", $0) }

                ZStack(alignment: .topLeading) {
                    ForEach(0..<3, id: \.self) { index in
                        Path { path in
                            let y = rect.minY + rect.height * CGFloat(index) / 2
                            path.move(to: CGPoint(x: rect.minX, y: y))
                            path.addLine(to: CGPoint(x: rect.maxX, y: y))
                        }
                        .stroke(Color.primary.opacity(0.06), lineWidth: 0.8)
                    }

                    if points.count > 1 {
                        ChartMath.areaPath(points, baseline: rect.maxY)
                            .fill(
                                LinearGradient(
                                    colors: [tint.opacity(0.28), tint.opacity(0.02)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                        ChartMath.smoothPath(points)
                            .stroke(tint, style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                    } else if let point = points.first {
                        Circle()
                            .fill(tint)
                            .frame(width: 6, height: 6)
                            .position(point)
                    }

                    if showsExtremeLabels, values.count > 1,
                       let maxIndex = values.indices.max(by: { values[$0] < values[$1] }),
                       let minIndex = values.indices.min(by: { values[$0] < values[$1] }),
                       maxIndex != minIndex {
                        Text(formatter(values[maxIndex]))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.primary)
                            .monospacedDigit()
                            .position(
                                x: clampX(points[maxIndex].x, width: size.width),
                                y: max(points[maxIndex].y - 10, 6)
                            )
                        Text(formatter(values[minIndex]))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.primary)
                            .monospacedDigit()
                            .position(
                                x: clampX(points[minIndex].x, width: size.width),
                                y: min(points[minIndex].y + 10, size.height - 4)
                            )
                    }
                }
                .frame(width: size.width, height: size.height, alignment: .topLeading)
            }
            .frame(height: chartHeight)

            if !labels.isEmpty {
                GeometryReader { geo in
                    let width = geo.size.width
                    ForEach(labels) { label in
                        let ratio = values.count > 1 ? CGFloat(label.index) / CGFloat(values.count - 1) : 0.5
                        Text(label.text)
                            .font(.caption2)
                            .foregroundStyle(CYTheme.secondaryText)
                            .position(x: clampX(2 + (width - 4) * ratio, width: width, margin: 16), y: 7)
                    }
                }
                .frame(height: 14)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("趋势曲线")
    }
}

/// 可按住左右滑动选中的大号曲线/柱状图：全区域命中 + 高优先级拖拽 + 跟随气泡读数。
struct InteractiveLineChart: View {
    let values: [Double]
    let labels: [ChartLabel]
    var tint: Color = CYTheme.accent
    var barMode: Bool = false
    var valueFormatter: (Double) -> String
    var showsBubble: Bool = true
    var leadingInset: CGFloat = 46
    var bubbleTitle: ((Int) -> String)? = nil
    @Binding var selectedIndex: Int?

    private var range: (min: Double, max: Double) {
        if barMode {
            let high = max(values.max() ?? 0, 0.2)
            return (0, high * 1.15)
        }
        return ChartMath.niceRange(values)
    }

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let leading = leadingInset
            let trailing: CGFloat = 10
            let top: CGFloat = showsBubble ? 40 : 14
            let bottom: CGFloat = 24
            let plot = CGRect(
                x: leading,
                y: top,
                width: max(size.width - leading - trailing, 1),
                height: max(size.height - top - bottom, 1)
            )
            let points = ChartMath.points(values: values, in: plot, minValue: range.min, maxValue: range.max)

            ZStack(alignment: .topLeading) {
                ForEach(0..<3, id: \.self) { index in
                    let ratio = CGFloat(index) / 2
                    let y = plot.minY + plot.height * ratio
                    Path { path in
                        path.move(to: CGPoint(x: plot.minX, y: y))
                        path.addLine(to: CGPoint(x: plot.maxX, y: y))
                    }
                    .stroke(
                        Color.primary.opacity(0.08),
                        style: StrokeStyle(lineWidth: 0.8, dash: index == 2 ? [2, 3] : [])
                    )
                    let value = range.max - (range.max - range.min) * Double(ratio)
                    Text(valueFormatter(value))
                        .font(.caption2)
                        .foregroundStyle(CYTheme.secondaryText)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(width: leading - 8, alignment: .trailing)
                        .position(x: (leading - 8) / 2, y: y)
                }

                if barMode {
                    ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                        let point = points[index]
                        let barHeight = max(plot.maxY - point.y, value > 0 ? 2 : 1.5)
                        let barWidth = max(min(plot.width / CGFloat(max(values.count, 1)) * 0.55, 14), 2)
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(tint.opacity(value > 0 ? 0.78 : 0.16))
                            .frame(width: barWidth, height: barHeight)
                            .position(x: point.x, y: plot.maxY - barHeight / 2)
                    }
                } else if points.count > 1 {
                    ChartMath.areaPath(points, baseline: plot.maxY)
                        .fill(
                            LinearGradient(
                                colors: [tint.opacity(0.26), tint.opacity(0.02)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    ChartMath.smoothPath(points)
                        .stroke(tint, style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
                } else if let point = points.first {
                    Circle().fill(tint).frame(width: 6, height: 6).position(point)
                }

                ForEach(labels) { label in
                    if label.index >= 0 && label.index < points.count {
                        Text(label.text)
                            .font(.caption2)
                            .foregroundStyle(CYTheme.secondaryText)
                            .position(
                                x: clampX(points[label.index].x, width: size.width, margin: 16),
                                y: size.height - 8
                            )
                    }
                }

                if let selectedIndex, selectedIndex >= 0, selectedIndex < points.count {
                    let point = points[selectedIndex]
                    Path { path in
                        path.move(to: CGPoint(x: point.x, y: plot.minY))
                        path.addLine(to: CGPoint(x: point.x, y: plot.maxY))
                    }
                    .stroke(Color.primary.opacity(0.28), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))

                    if !barMode {
                        Circle()
                            .fill(CYTheme.cardBackground)
                            .frame(width: 13, height: 13)
                            .overlay(Circle().stroke(tint, lineWidth: 3))
                            .position(point)
                    } else {
                        Circle()
                            .fill(tint)
                            .frame(width: 5, height: 5)
                            .position(x: point.x, y: max(point.y, plot.maxY - 2))
                    }

                    if showsBubble && selectedIndex < values.count {
                        let rawTitle = bubbleTitle?(selectedIndex)
                        let valueText = valueFormatter(values[selectedIndex])
                        let bubble = rawTitle.map { "\($0) · \(valueText)" } ?? valueText
                        Text(bubble)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.white)
                            .monospacedDigit()
                            .lineLimit(1)
                            .fixedSize()
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(tint))
                            .position(
                                x: clampX(point.x, width: size.width, margin: min(80, size.width * 0.3)),
                                y: 15
                            )
                    }
                }
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .contentShape(Rectangle())
            .highPriorityGesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .onChanged { gesture in
                        guard !values.isEmpty else { return }
                        let plotWidth = max(plot.width, 1)
                        let ratio = min(max((gesture.location.x - plot.minX) / plotWidth, 0), 1)
                        let raw = Int((ratio * CGFloat(max(values.count - 1, 1))).rounded())
                        let clamped = min(max(raw, 0), max(values.count - 1, 0))
                        if clamped != selectedIndex {
                            selectedIndex = clamped
                        }
                    }
            )
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("可拖动趋势曲线")
        .accessibilityHint("按住图表并左右滑动，查看每个时间点的数值")
        .accessibilityValue(selectedAccessibilityValue)
    }

    private var selectedAccessibilityValue: String {
        guard let selectedIndex, selectedIndex >= 0, selectedIndex < values.count else { return "" }
        return valueFormatter(values[selectedIndex])
    }
}

/// 逐日最高/最低温度双曲线图，支持按住滑动并显示选中日期气泡。
struct DailyTrendChart: View {
    let highs: [Double]
    let lows: [Double]
    let labels: [ChartLabel]
    var valueFormatter: (Double) -> String
    var bubbleText: ((Int) -> String)? = nil
    @Binding var selectedIndex: Int?

    private var range: (min: Double, max: Double) {
        ChartMath.niceRange(highs + lows)
    }

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let leading: CGFloat = 40
            let trailing: CGFloat = 10
            let top: CGFloat = bubbleText != nil ? 40 : 12
            let bottom: CGFloat = 22
            let plot = CGRect(
                x: leading,
                y: top,
                width: max(size.width - leading - trailing, 1),
                height: max(size.height - top - bottom, 1)
            )
            let highPoints = ChartMath.points(values: highs, in: plot, minValue: range.min, maxValue: range.max)
            let lowPoints = ChartMath.points(values: lows, in: plot, minValue: range.min, maxValue: range.max)
            let highColor = Color(red: 0.99, green: 0.62, blue: 0.18)
            let lowColor = Color(red: 0.29, green: 0.56, blue: 0.98)

            ZStack(alignment: .topLeading) {
                ForEach(0..<3, id: \.self) { index in
                    let ratio = CGFloat(index) / 2
                    let y = plot.minY + plot.height * ratio
                    Path { path in
                        path.move(to: CGPoint(x: plot.minX, y: y))
                        path.addLine(to: CGPoint(x: plot.maxX, y: y))
                    }
                    .stroke(Color.primary.opacity(0.07), lineWidth: 0.8)
                    let value = range.max - (range.max - range.min) * Double(ratio)
                    Text(valueFormatter(value))
                        .font(.caption2)
                        .foregroundStyle(CYTheme.secondaryText)
                        .monospacedDigit()
                        .frame(width: leading - 8, alignment: .trailing)
                        .position(x: (leading - 8) / 2, y: y)
                }

                if highPoints.count > 1 && lowPoints.count == highPoints.count {
                    ChartMath.bandPath(highPoints, lower: lowPoints)
                        .fill(
                            LinearGradient(
                                colors: [highColor.opacity(0.12), lowColor.opacity(0.10)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    ChartMath.smoothPath(highPoints)
                        .stroke(highColor, style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                    ChartMath.smoothPath(lowPoints)
                        .stroke(lowColor, style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))

                    ForEach(Array(highPoints.enumerated()), id: \.offset) { index, point in
                        if selectedIndex == index || index == 0 || index == highPoints.count - 1 {
                            Circle()
                                .fill(highColor)
                                .frame(width: 6, height: 6)
                                .position(point)
                        }
                    }
                    ForEach(Array(lowPoints.enumerated()), id: \.offset) { index, point in
                        if selectedIndex == index || index == 0 || index == lowPoints.count - 1 {
                            Circle()
                                .fill(lowColor)
                                .frame(width: 6, height: 6)
                                .position(point)
                        }
                    }
                }

                ForEach(labels) { label in
                    if label.index >= 0 && label.index < highPoints.count {
                        Text(label.text)
                            .font(.caption2)
                            .foregroundStyle(CYTheme.secondaryText)
                            .position(
                                x: clampX(highPoints[label.index].x, width: size.width, margin: 14),
                                y: size.height - 7
                            )
                    }
                }

                if let selectedIndex, selectedIndex >= 0, selectedIndex < highPoints.count {
                    let high = highPoints[selectedIndex]
                    let low = lowPoints[selectedIndex]
                    Path { path in
                        path.move(to: CGPoint(x: high.x, y: plot.minY))
                        path.addLine(to: CGPoint(x: high.x, y: plot.maxY))
                    }
                    .stroke(Color.primary.opacity(0.25), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    Circle().fill(highColor).frame(width: 9, height: 9).position(high)
                    Circle().fill(lowColor).frame(width: 9, height: 9).position(low)

                    if let bubbleText {
                        Text(bubbleText(selectedIndex))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.white)
                            .monospacedDigit()
                            .lineLimit(1)
                            .fixedSize()
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(Color.primary.opacity(0.82)))
                            .position(
                                x: clampX(high.x, width: size.width, margin: min(82, size.width * 0.3)),
                                y: 15
                            )
                    }
                }
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .contentShape(Rectangle())
            .highPriorityGesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .local)
                    .onChanged { gesture in
                        guard !highs.isEmpty else { return }
                        let plotWidth = max(plot.width, 1)
                        let ratio = min(max((gesture.location.x - plot.minX) / plotWidth, 0), 1)
                        let raw = Int((ratio * CGFloat(max(highs.count - 1, 1))).rounded())
                        let clamped = min(max(raw, 0), max(highs.count - 1, 0))
                        if clamped != selectedIndex {
                            selectedIndex = clamped
                        }
                    }
            )
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("最高最低温度趋势曲线")
        .accessibilityHint("按住图表并左右滑动，查看任意一天的高低温")
        .accessibilityValue(selectedTrendValue)
    }

    private var selectedTrendValue: String {
        guard let selectedIndex, selectedIndex >= 0, selectedIndex < highs.count else { return "" }
        if let bubbleText {
            return bubbleText(selectedIndex)
        }
        return "\(valueFormatter(highs[selectedIndex])) / \(valueFormatter(lows[selectedIndex]))"
    }
}