import SwiftUI
import Foundation

struct HourlyCard: View {
    let hourly: CYHourly?
    var cityName: String? = nil

    @EnvironmentObject private var settings: AppSettings
    @State private var showDetail = false
    @State private var selectedIndex: Int? = 0

    /// 卡片内可滑动查看 48 小时；首屏展示最近数小时。
    private var points: [HourlyPoint] {
        Array((hourly?.hourlyPoints ?? []).prefix(48))
    }

    private var selectedPoint: HourlyPoint? {
        guard !points.isEmpty else { return nil }
        let index = min(max(selectedIndex ?? 0, 0), points.count - 1)
        return points[index]
    }

    private var enabledFields: [HourlyCardField] {
        HourlyCardField.allCases.filter { settings.hourlyFields.contains($0) }
    }

    var body: some View {
        if !points.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                header

                if settings.hourlyChartEnabled, let point = selectedPoint {
                    readout(point)
                    HourlyBandView(points: points, chartEnabled: true, selectedIndex: $selectedIndex)
                } else {
                    HourlyBandView(points: points, chartEnabled: false, selectedIndex: $selectedIndex)
                }
            }
            .cyCard()
            .sheet(isPresented: $showDetail) {
                HourlyDetailView(
                    cityName: cityName,
                    hourly: hourly,
                    initialMetric: settings.defaultHourlyMetric,
                    initialIndex: selectedIndex ?? 0
                )
                .environmentObject(settings)
            }
            .onChange(of: points.count) { _, count in
                guard count > 0 else {
                    selectedIndex = nil
                    return
                }
                if let index = selectedIndex, index >= count {
                    selectedIndex = count - 1
                }
            }
            .onChange(of: cityName) { _, _ in
                selectedIndex = 0
            }
        }
    }

    private var header: some View {
        HStack(spacing: 2) {
            SectionTitle(title: "逐小时预报", systemImage: "clock")
            Spacer()
            CardHeaderButton(title: "趋势") {
                showDetail = true
            }
            .accessibilityLabel("查看逐小时趋势与详情")

            Menu {
                Button {
                    withAnimation(.snappy(duration: 0.28)) {
                        settings.hourlyChartEnabled.toggle()
                    }
                } label: {
                    Label(settings.hourlyChartEnabled ? "隐藏温度曲线" : "显示温度曲线",
                          systemImage: settings.hourlyChartEnabled ? "chart.xyaxis.line" : "chart.xyaxis.line")
                }
                Section("显示内容") {
                    ForEach(HourlyCardField.allCases) { field in
                        Button {
                            settings.setHourlyField(field, enabled: !settings.hourlyFields.contains(field))
                        } label: {
                            Label(field.title, systemImage: settings.hourlyFields.contains(field) ? "checkmark.circle.fill" : "circle")
                        }
                    }
                }
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(CYTheme.accent)
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("自定义逐小时预报与曲线图")
        }
    }

    private func readout(_ point: HourlyPoint) -> some View {
        HStack(spacing: 8) {
            WeatherIcon(
                code: point.skycon,
                isNight: SkyconStyle.isNight(datetime: point.datetime),
                size: 24
            )
            .frame(width: 24, height: 24)

            VStack(alignment: .leading, spacing: 1) {
                Text(point.id == 0 ? "现在" : "\(point.shortDate) \(point.timeLabel)")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                Text(SkyconStyle.name(point.skycon))
                    .font(.caption2)
                    .foregroundStyle(CYTheme.secondaryText)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            VStack(alignment: .trailing, spacing: 1) {
                Text(settings.temperature(point.temperature))
                    .font(.headline.weight(.semibold))
                    .monospacedDigit()
                Text(readoutDetail(point))
                    .font(.caption2)
                    .foregroundStyle(CYTheme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .monospacedDigit()
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func readoutDetail(_ point: HourlyPoint) -> String {
        var parts: [String] = []
        if let probability = point.precipitationProbability, probability > 0 {
            parts.append("降水 \(Int(probability.rounded()))%")
        }
        if let humidity = point.humidity {
            parts.append("湿度 \(CYFormat.percent(humidity))")
        }
        if let wind = point.windSpeed {
            parts.append("风 \(settings.windSpeed(wind))")
        }
        return parts.prefix(2).joined(separator: " · ")
    }
}

// MARK: - 曲线与小时列共用同一个 ScrollView

private struct HourlyBandView: View {
    let points: [HourlyPoint]
    let chartEnabled: Bool
    @Binding var selectedIndex: Int?

    @EnvironmentObject private var settings: AppSettings
    @State private var scrollX: CGFloat = 0
    @State private var isUserScrolling = false

    let cellWidth: CGFloat = 58
    let axisWidth: CGFloat = 30
    let chartHeight: CGFloat = 106

    private var enabledFields: [HourlyCardField] {
        HourlyCardField.allCases.filter { settings.hourlyFields.contains($0) }
    }

    /// 根据附加字段数量估算小时列高度，避免内容被裁切。
    private var rowHeight: CGFloat {
        82 + CGFloat(enabledFields.count) * 15
    }

    private var chartValues: [Double] {
        var last: Double = 0
        var hasValue = false
        return points.map { point in
            if let temperature = point.temperature {
                last = settings.temperatureNumber(temperature)
                hasValue = true
            }
            return hasValue ? last : 0
        }
    }

    private var axis: (lower: Double, upper: Double, ticks: [Double]) {
        let values = chartValues
        return ChartMath.axis(min: values.min() ?? 0, max: values.max() ?? 1)
    }

    var body: some View {
        let values = chartValues
        let currentAxis = axis
        GeometryReader { geo in
            let width = geo.size.width
            let totalWidth = cellWidth * CGFloat(points.count)
            let scrollWidth = max(width - (chartEnabled ? axisWidth : 0), 1)

            HStack(alignment: .top, spacing: 0) {
                if chartEnabled {
                    HourlyYAxis(axis: currentAxis, height: chartHeight)
                        .frame(width: axisWidth, height: chartHeight)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    VStack(spacing: 0) {
                        if chartEnabled {
                            HourlyCurveCanvas(
                                values: values,
                                axis: currentAxis,
                                selectedIndex: selectedIndex,
                                cellWidth: cellWidth
                            )
                            .frame(width: totalWidth, height: chartHeight)
                        }

                        HStack(spacing: 0) {
                            ForEach(points) { point in
                                hourColumn(point)
                                    .frame(width: cellWidth)
                                    .id(point.id)
                            }
                        }
                        .frame(width: totalWidth)
                    }
                }
                .frame(width: scrollWidth)
                .onScrollGeometryChange(for: CGFloat.self) { geometry in
                    geometry.contentOffset.x
                } action: { _, newValue in
                    scrollX = newValue
                    if isUserScrolling {
                        updateSelection(offset: newValue, viewport: scrollWidth)
                    }
                }
                .onScrollPhaseChange { oldPhase, newPhase in
                    if newPhase == .idle {
                        if isUserScrolling {
                            updateSelection(offset: scrollX, viewport: scrollWidth)
                        }
                        isUserScrolling = false
                    } else if oldPhase == .idle {
                        isUserScrolling = true
                    }
                }
            }
        }
        .frame(height: chartEnabled ? chartHeight + rowHeight : rowHeight)
    }

    private func updateSelection(offset: CGFloat, viewport: CGFloat) {
        guard !points.isEmpty else { return }
        let center = max(offset, 0) + viewport * 0.5
        let raw = Int((center / cellWidth).rounded())
        let clamped = min(max(raw, 0), points.count - 1)
        if selectedIndex != clamped {
            selectedIndex = clamped
        }
    }

    private func hourColumn(_ point: HourlyPoint) -> some View {
        let selected = (selectedIndex ?? 0) == point.id
        let fields = enabledFields
        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                selectedIndex = point.id
            }
        } label: {
            VStack(spacing: 4) {
                Text(columnTime(point))
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(selected ? .primary : CYTheme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                WeatherIcon(
                    code: point.skycon,
                    isNight: SkyconStyle.isNight(datetime: point.datetime),
                    size: 24
                )
                .frame(height: 24)
                Text(settings.temperature(point.temperature))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                ForEach(Array(fields.enumerated()), id: \.offset) { _, field in
                    let line = fieldLine(point, field: field)
                    Text(line.text.isEmpty ? " " : line.text)
                        .font(.system(size: 10))
                        .foregroundStyle(line.color)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .frame(height: 14)
                }
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity)
            .background(
                selected ? Color.primary.opacity(0.07) : Color.clear,
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(CardPressStyle(scale: 0.96))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(point.detailTime) \(SkyconStyle.name(point.skycon)) \(settings.temperature(point.temperature))")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func columnTime(_ point: HourlyPoint) -> String {
        if point.id == 0 { return "现在" }
        if point.hour == 0 { return point.shortDate }
        return point.timeLabel
    }

    private func fieldLine(_ point: HourlyPoint, field: HourlyCardField) -> (text: String, color: Color) {
        switch field {
        case .precipitationProbability:
            guard let value = point.precipitationProbability, value > 0 else { return ("", .clear) }
            return ("\(Int(value.rounded()))%", .blue)
        case .precipitationAmount:
            guard let value = point.precipitation, value > 0.01 else { return ("", .clear) }
            return (settings.precipitation(value), .blue)
        case .wind:
            guard let value = point.windSpeed else { return ("", .clear) }
            return (settings.windSpeed(value), CYTheme.secondaryText)
        case .humidity:
            guard let value = point.humidity else { return ("", .clear) }
            return (CYFormat.percent(value), CYTheme.secondaryText)
        case .aqi:
            guard let value = point.aqiChn else { return ("", .clear) }
            return ("AQI \(Int(value.rounded()))", Color.cyHex(CYFormat.aqiColorHex(value)))
        }
    }
}

// MARK: - 逐小时温度曲线（与小时列同宽同步滚动）

private struct HourlyYAxis: View {
    let axis: (lower: Double, upper: Double, ticks: [Double])
    let height: CGFloat

    var body: some View {
        let top: CGFloat = 10
        let bottom: CGFloat = 10
        let plotHeight = max(height - top - bottom, 1)
        let span = max(axis.upper - axis.lower, 0.0001)

        ZStack(alignment: .topLeading) {
            ForEach(Array(axis.ticks.enumerated()), id: \.offset) { _, tick in
                let ratio = min(max((tick - axis.lower) / span, 0), 1)
                Text("\(Int(tick.rounded()))°")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(CYTheme.tertiaryText)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: 26, alignment: .trailing)
                    .position(x: 13, y: top + plotHeight * CGFloat(1 - ratio))
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

private struct HourlyCurveCanvas: View {
    let values: [Double]
    let axis: (lower: Double, upper: Double, ticks: [Double])
    let selectedIndex: Int?
    let cellWidth: CGFloat
    var tint: Color = Color(red: 0.99, green: 0.58, blue: 0.18)

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let top: CGFloat = 10
            let bottom: CGFloat = 10
            let plotHeight = max(height - top - bottom, 1)
            let baseline = top + plotHeight
            let span = max(axis.upper - axis.lower, 0.0001)
            let yPosition: (Double) -> CGFloat = { value in
                let ratio = min(max((value - axis.lower) / span, 0), 1)
                return top + plotHeight * CGFloat(1 - ratio)
            }

            ZStack(alignment: .topLeading) {
                ForEach(Array(axis.ticks.enumerated()), id: \.offset) { _, tick in
                    Path { path in
                        let y = yPosition(tick)
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: width, y: y))
                    }
                    .stroke(Color.primary.opacity(0.07), lineWidth: 0.8)
                }

                let points = values.enumerated().map { index, value in
                    CGPoint(x: (CGFloat(index) + 0.5) * cellWidth, y: yPosition(value))
                }

                if points.count > 1 {
                    ChartMath.areaPath(points, baseline: baseline)
                        .fill(
                            LinearGradient(
                                colors: [tint.opacity(0.24), tint.opacity(0.02)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    ChartMath.smoothPath(points)
                        .stroke(tint, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                } else if let point = points.first {
                    Circle()
                        .fill(tint)
                        .frame(width: 6, height: 6)
                        .position(point)
                }

                if let selectedIndex, selectedIndex >= 0, selectedIndex < values.count {
                    let x = (CGFloat(selectedIndex) + 0.5) * cellWidth
                    Path { path in
                        path.move(to: CGPoint(x: x, y: top))
                        path.addLine(to: CGPoint(x: x, y: baseline))
                    }
                    .stroke(Color.primary.opacity(0.24), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))

                    Circle()
                        .fill(CYTheme.cardBackground)
                        .frame(width: 12, height: 12)
                        .overlay(Circle().stroke(tint, lineWidth: 3))
                        .position(x: x, y: yPosition(values[selectedIndex]))
                }
            }
            .frame(width: width, height: height, alignment: .topLeading)
        }
        .accessibilityHidden(true)
    }
}