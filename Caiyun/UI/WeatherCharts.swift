import SwiftUI

struct ChartLabel: Identifiable, Equatable {
    let index: Int
    let text: String
    var id: Int { index }
}

enum ChartMath {
    /// 把 Catmull-Rom 平滑曲线段直接追加到当前子路径。
    static func addSmoothCurves(to path: inout Path, points: [CGPoint]) {
        guard points.count > 1 else { return }
        for index in 0..<(points.count - 1) {
            let p0 = points[max(index - 1, 0)]
            let p1 = points[index]
            let p2 = points[index + 1]
            let p3 = points[min(index + 2, points.count - 1)]
            let control1 = CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6)
            let control2 = CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6)
            path.addCurve(to: p2, control1: control1, control2: control2)
        }
    }

    static func smoothPath(_ points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        addSmoothCurves(to: &path, points: points)
        return path
    }

    /// 曲线下方的封闭面积。曲线段必须写进同一条子路径，
    /// 否则 addPath 不会推进当前点，闭合时会被连成一个三角形。
    static func areaPath(_ points: [CGPoint], baseline: CGFloat) -> Path {
        var path = Path()
        guard let first = points.first, let last = points.last else { return path }
        path.move(to: CGPoint(x: first.x, y: baseline))
        path.addLine(to: first)
        addSmoothCurves(to: &path, points: points)
        path.addLine(to: CGPoint(x: last.x, y: baseline))
        path.closeSubpath()
        return path
    }

    static func bandPath(upper: [CGPoint], lower: [CGPoint]) -> Path {
        var path = Path()
        guard let first = upper.first, let last = upper.last, !lower.isEmpty else { return path }
        path.move(to: first)
        for point in upper.dropFirst() { path.addLine(to: point) }
        path.addLine(to: CGPoint(x: last.x, y: lower[lower.count - 1].y))
        for point in lower.reversed() { path.addLine(to: point) }
        path.closeSubpath()
        return path
    }

    /// 取整到 1 / 2 / 5 × 10^n 的“整齐”步长。
    static func niceStep(_ raw: Double) -> Double {
        guard raw > 0, raw.isFinite else { return 1 }
        let exponent = floor(log10(raw))
        let base = pow(10, exponent)
        let fraction = raw / base
        let nice: Double
        if fraction <= 1 { nice = 1 }
        else if fraction <= 2 { nice = 2 }
        else if fraction <= 5 { nice = 5 }
        else { nice = 10 }
        return nice * base
    }

    /// 纵轴范围与刻度：上下限对齐到步长，保证相邻刻度标签不会重复。
    static func axis(min low: Double, max high: Double) -> (lower: Double, upper: Double, ticks: [Double]) {
        var lo = min(low, high)
        var hi = max(low, high)
        if !lo.isFinite || !hi.isFinite { return (0, 1, [0, 0.5, 1]) }
        if hi - lo < 0.0001 {
            lo -= 1
            hi += 1
        }
        let step = niceStep((hi - lo) / 2)
        let lower = floor(lo / step) * step
        var upper = ceil(hi / step) * step
        if upper - lower < step * 2 { upper = lower + step * 2 }
        var ticks: [Double] = []
        var value = lower
        while value <= upper + step * 0.001 {
            ticks.append(value)
            value += step
        }
        return (lower, upper, ticks)
    }
}

/// 原生横向滚动的趋势曲线：
/// 使用系统 ScrollView 的惯性、减速与方向锁定，不再叠加 DragGesture，
/// 因此不会抢走页面上下滚动，也不会出现“手指越拖越快/越慢”的割裂感。
/// 滚动时选中点自动跟随视口中心；内容不足一屏时点按图表即可选取对应数据点。
struct ScrollableTrendChart: View {
    let values: [Double]
    var secondaryValues: [Double]? = nil
    let labels: [ChartLabel]
    var tint: Color = CYTheme.accent
    var secondaryTint: Color = Color(red: 0.29, green: 0.56, blue: 0.98)
    var barMode: Bool = false
    var visibleCount: Int = 24
    var axisWidth: CGFloat = 34
    /// 自定义每个数据点的横向间距；不传则按 visibleCount 自动铺满一屏。
    var pointSpacing: CGFloat? = nil
    var valueFormatter: (Double) -> String
    var showsBubble: Bool = true
    var bubbleTitle: ((Int) -> String)? = nil
    var bubbleExtra: ((Int) -> String)? = nil
    var initialIndex: Int? = nil
    @Binding var selectedIndex: Int?

    @State private var scrollX: CGFloat = 0
    @State private var isUserScrolling = false

    private struct ChartLayout {
        let size: CGSize
        let axisWidth: CGFloat
        let top: CGFloat
        let plotHeight: CGFloat
        let pad: CGFloat
        let spacing: CGFloat
        let visibleWidth: CGFloat
        let contentWidth: CGFloat
        let lower: Double
        let upper: Double
        let ticks: [Double]

        var baseline: CGFloat { top + plotHeight }

        func x(_ index: Int) -> CGFloat { pad + CGFloat(index) * spacing }

        func y(_ value: Double) -> CGFloat {
            let span = max(upper - lower, 0.0001)
            let ratio = min(max((value - lower) / span, 0), 1)
            return top + plotHeight * CGFloat(1 - ratio)
        }
    }

    private var hasSecondary: Bool {
        guard let secondaryValues else { return false }
        return secondaryValues.count == values.count && values.count > 1
    }

    private func makeLayout(size: CGSize) -> ChartLayout {
        let top: CGFloat = showsBubble ? 38 : 12
        let bottom: CGFloat = 22
        let pad: CGFloat = 10
        let visibleWidth = max(size.width - axisWidth, 1)
        let spacing: CGFloat
        if let pointSpacing, pointSpacing > 0 {
            spacing = pointSpacing
        } else {
            spacing = max((visibleWidth - 2 * pad) / CGFloat(max(visibleCount - 1, 1)), 1)
        }
        let contentWidth = max(visibleWidth, 2 * pad + CGFloat(max(values.count - 1, 0)) * spacing)

        let axisInfo: (lower: Double, upper: Double, ticks: [Double])
        if barMode {
            axisInfo = ChartMath.axis(min: 0, max: max(values.max() ?? 0, 0.0001) * 1.1)
        } else if let secondaryValues, hasSecondary {
            let low = min(values.min() ?? 0, secondaryValues.min() ?? 0)
            let high = max(values.max() ?? 1, secondaryValues.max() ?? 1)
            axisInfo = ChartMath.axis(min: low, max: high)
        } else {
            axisInfo = ChartMath.axis(min: values.min() ?? 0, max: values.max() ?? 1)
        }

        return ChartLayout(
            size: size,
            axisWidth: axisWidth,
            top: top,
            plotHeight: max(size.height - top - bottom, 1),
            pad: pad,
            spacing: spacing,
            visibleWidth: visibleWidth,
            contentWidth: contentWidth,
            lower: axisInfo.lower,
            upper: axisInfo.upper,
            ticks: axisInfo.ticks
        )
    }

    var body: some View {
        GeometryReader { geo in
            let layout = makeLayout(size: geo.size)
            ZStack(alignment: .topLeading) {
                ScrollViewReader { proxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        plotContent(layout)
                            .frame(width: layout.contentWidth, height: layout.size.height, alignment: .topLeading)
                    }
                    .frame(width: layout.visibleWidth, height: layout.size.height)
                    .onScrollGeometryChange(for: CGFloat.self) { geometry in
                        geometry.contentOffset.x
                    } action: { _, newValue in
                        scrollX = newValue
                        if isUserScrolling {
                            updateSelection(scrollX: newValue, layout: layout)
                        }
                    }
                    .onScrollPhaseChange { oldPhase, newPhase in
                        if newPhase == .idle {
                            if isUserScrolling {
                                updateSelection(scrollX: scrollX, layout: layout)
                            }
                            isUserScrolling = false
                        } else if oldPhase == .idle {
                            isUserScrolling = true
                        }
                    }
                    .task {
                        guard let initialIndex, initialIndex > 0, initialIndex < values.count else { return }
                        try? await Task.sleep(nanoseconds: 180_000_000)
                        proxy.scrollTo(initialIndex, anchor: .center)
                    }
                }
                .frame(width: layout.visibleWidth, height: layout.size.height)
                .padding(.leading, layout.axisWidth)

                selectionOverlay(layout)
            }
            .frame(width: layout.size.width, height: layout.size.height, alignment: .topLeading)
            .contentShape(Rectangle())
            .simultaneousGesture(
                SpatialTapGesture()
                    .onEnded { value in
                        guard !values.isEmpty, value.location.x >= layout.axisWidth else { return }
                        let contentX = value.location.x - layout.axisWidth + max(scrollX, 0) - layout.pad
                        let raw = Int((contentX / max(layout.spacing, 1)).rounded())
                        let clamped = min(max(raw, 0), values.count - 1)
                        if selectedIndex != clamped {
                            selectedIndex = clamped
                        }
                    }
            )
        }
        .onChange(of: values.count) { _, count in
            guard count > 0 else {
                selectedIndex = nil
                return
            }
            if let index = selectedIndex, index >= count {
                selectedIndex = count - 1
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(hasSecondary ? "最高最低温度趋势曲线" : "可滑动趋势曲线"))
        .accessibilityHint("左右滑动查看曲线，点按数据点查看详情")
        .accessibilityValue(Text(selectedAccessibilityValue))
        .accessibilityAdjustableAction { direction in
            guard !values.isEmpty else { return }
            let current = selectedIndex ?? 0
            switch direction {
            case .increment:
                selectedIndex = min(current + 1, values.count - 1)
            case .decrement:
                selectedIndex = max(current - 1, 0)
            @unknown default:
                break
            }
        }
    }

    private func updateSelection(scrollX: CGFloat, layout: ChartLayout) {
        guard !values.isEmpty else { return }
        let contentCenter = max(scrollX, 0) + layout.visibleWidth / 2 - layout.pad
        let raw = Int((contentCenter / max(layout.spacing, 1)).rounded())
        let clamped = min(max(raw, 0), values.count - 1)
        if selectedIndex != clamped {
            selectedIndex = clamped
        }
    }

    // MARK: - 可滚动的曲线内容

    @ViewBuilder
    private func plotContent(_ layout: ChartLayout) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(layout.ticks.enumerated()), id: \.offset) { _, tick in
                Path { path in
                    let y = layout.y(tick)
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: layout.contentWidth, y: y))
                }
                .stroke(Color.primary.opacity(0.07), lineWidth: 0.8)
            }

            if barMode {
                ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                    let barHeight = max(layout.baseline - layout.y(value), value > 0 ? 2 : 1.5)
                    let barWidth = max(min(layout.spacing * 0.55, 14), 1.5)
                    RoundedRectangle(cornerRadius: min(barWidth / 2, 3), style: .continuous)
                        .fill(tint.opacity(value > 0 ? 0.8 : 0.16))
                        .frame(width: barWidth, height: barHeight)
                        .position(x: layout.x(index), y: layout.baseline - barHeight / 2)
                }
            } else {
                let points = values.enumerated().map { CGPoint(x: layout.x($0.offset), y: layout.y($0.element)) }
                if hasSecondary, let secondaryValues {
                    let secondaryPoints = secondaryValues.enumerated().map { CGPoint(x: layout.x($0.offset), y: layout.y($0.element)) }
                    ChartMath.bandPath(upper: points, lower: secondaryPoints)
                        .fill(
                            LinearGradient(
                                colors: [tint.opacity(0.14), secondaryTint.opacity(0.12)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    ChartMath.smoothPath(secondaryPoints)
                        .stroke(secondaryTint, style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                }
                if points.count > 1 {
                    if !hasSecondary {
                        ChartMath.areaPath(points, baseline: layout.baseline)
                            .fill(
                                LinearGradient(
                                    colors: [tint.opacity(0.26), tint.opacity(0.02)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    }
                    ChartMath.smoothPath(points)
                        .stroke(tint, style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
                } else if let point = points.first {
                    Circle()
                        .fill(tint)
                        .frame(width: 6, height: 6)
                        .position(point)
                }
            }

            ForEach(labels) { label in
                if label.index >= 0, label.index < values.count {
                    Text(label.text)
                        .font(.caption2)
                        .foregroundStyle(CYTheme.secondaryText)
                        .fixedSize()
                        .position(
                            x: min(max(layout.x(label.index), 18), max(layout.contentWidth - 18, 18)),
                            y: layout.size.height - 8
                        )
                }
            }

            ForEach(0..<values.count, id: \.self) { index in
                Color.clear
                    .frame(width: 1, height: 1)
                    .position(x: layout.x(index), y: 0)
                    .id(index)
            }
        }
    }

    // MARK: - 固定的纵轴刻度与选中指示

    @ViewBuilder
    private func selectionOverlay(_ layout: ChartLayout) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(layout.ticks.enumerated()), id: \.offset) { _, tick in
                Text(valueFormatter(tick))
                    .font(.caption2)
                    .foregroundStyle(CYTheme.secondaryText)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: max(layout.axisWidth - 6, 10), alignment: .trailing)
                    .position(x: max(layout.axisWidth - 6, 10) / 2, y: layout.y(tick))
            }

            if let selectedIndex, selectedIndex >= 0, selectedIndex < values.count {
                let screenX = layout.axisWidth + layout.x(selectedIndex) - max(scrollX, 0)
                if screenX >= layout.axisWidth - 1, screenX <= layout.size.width + 1 {
                    Path { path in
                        path.move(to: CGPoint(x: screenX, y: layout.top))
                        path.addLine(to: CGPoint(x: screenX, y: layout.baseline))
                    }
                    .stroke(Color.primary.opacity(0.28), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))

                    if barMode {
                        Circle()
                            .fill(tint)
                            .frame(width: 6, height: 6)
                            .position(x: screenX, y: layout.y(values[selectedIndex]))
                    } else {
                        Circle()
                            .fill(CYTheme.cardBackground)
                            .frame(width: 13, height: 13)
                            .overlay(Circle().stroke(tint, lineWidth: 3))
                            .position(x: screenX, y: layout.y(values[selectedIndex]))
                        if hasSecondary, let secondaryValues {
                            Circle()
                                .fill(CYTheme.cardBackground)
                                .frame(width: 13, height: 13)
                                .overlay(Circle().stroke(secondaryTint, lineWidth: 3))
                                .position(x: screenX, y: layout.y(secondaryValues[selectedIndex]))
                        }
                    }

                    if showsBubble {
                        let text = bubbleText(selectedIndex)
                        let half = bubbleWidth(text) / 2
                        Text(text)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.white)
                            .monospacedDigit()
                            .lineLimit(1)
                            .fixedSize()
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(Color.black.opacity(0.78)))
                            .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 0.5))
                            .position(
                                x: min(max(screenX, half + 2), max(layout.size.width - half - 2, half + 2)),
                                y: 16
                            )
                    }
                }
            }
        }
        .frame(width: layout.size.width, height: layout.size.height, alignment: .topLeading)
        .allowsHitTesting(false)
    }

    // MARK: - 文本

    private func bubbleText(_ index: Int) -> String {
        var text = valueFormatter(values[index])
        if let title = bubbleTitle?(index), !title.isEmpty {
            text = "\(title) · \(text)"
        }
        if let extra = bubbleExtra?(index), !extra.isEmpty {
            text = "\(text) · \(extra)"
        }
        return text
    }

    /// 气泡宽度估算，只用于把气泡夹在可视范围内。
    private func bubbleWidth(_ text: String) -> CGFloat {
        var width: CGFloat = 20
        for scalar in text.unicodeScalars {
            width += scalar.value > 0x2E80 ? 11.4 : 6.6
        }
        return width
    }

    private var selectedAccessibilityValue: String {
        guard let selectedIndex, selectedIndex >= 0, selectedIndex < values.count else { return "" }
        return bubbleText(selectedIndex)
    }
}