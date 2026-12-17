import SwiftUI

struct AirQualityCard: View {
    let air: CYAirQuality?
    var hourly: CYHourlyAirQuality? = nil
    var cityName: String? = nil

    @EnvironmentObject private var settings: AppSettings
    @State private var showDetail = false
    @State private var selectedIndex: Int? = 0

    private var aqi: Double? {
        air?.aqi?.chn
    }

    private var levelText: String {
        if let chn = air?.description?.chn, !chn.isEmpty { return chn }
        return CYFormat.aqiLevel(aqi)
    }

    private var levelColor: Color {
        Color.cyHex(CYFormat.aqiColorHex(aqi))
    }

    private var hourlyItems: [CYHourlyAQI] {
        Array((hourly?.aqi ?? []).prefix(24))
    }

    private var hourlyValues: [Double] {
        var result: [Double] = []
        var last: Double = 0
        for item in hourlyItems {
            if let chn = item.value.chn { last = chn }
            result.append(last)
        }
        return result
    }

    var body: some View {
        if let air {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    SectionTitle(title: "空气质量", systemImage: "aqi.medium")
                    Spacer()
                    CardHeaderButton(title: "详情") {
                        showDetail = true
                    }
                    .accessibilityLabel("查看空气质量详情")
                }

                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(aqi.map { String(Int($0.rounded())) } ?? "--")
                        .font(.system(size: 40, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    Text(levelText)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(levelColor.opacity(0.16), in: Capsule())
                        .foregroundStyle(levelColor)
                    Spacer(minLength: 0)
                    if let usa = air.aqi?.usa {
                        Text("美标 \(Int(usa.rounded()))")
                            .font(.caption)
                            .foregroundStyle(CYTheme.secondaryText)
                            .monospacedDigit()
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { showDetail = true }

                AQIScaleBar(value: aqi)

                hourlyTrend

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 8)], spacing: 8) {
                    pollutantCard("PM2.5", air.pm25, unit: "μg/m³")
                    pollutantCard("PM10", air.pm10, unit: "μg/m³")
                    pollutantCard("O₃", air.o3, unit: "μg/m³")
                    pollutantCard("NO₂", air.no2, unit: "μg/m³")
                    pollutantCard("SO₂", air.so2, unit: "μg/m³")
                    pollutantCard("CO", air.co, unit: "mg/m³")
                }

                Text("AQI 国标 · 除 CO 为 mg/m³ 外，其余污染物为 μg/m³")
                    .font(.caption2)
                    .foregroundStyle(CYTheme.tertiaryText)
            }
            .cyCard()
            .sheet(isPresented: $showDetail) {
                AirQualityDetailView(air: air, hourly: hourly, cityName: cityName)
                    .environmentObject(settings)
                    .presentationDragIndicator(.visible)
            }
        }
    }

    @ViewBuilder
    private var hourlyTrend: some View {
        if hourlyItems.count > 1 {
            let values = hourlyValues
            let labels = stride(from: 0, to: hourlyItems.count, by: 6).map { index in
                ChartLabel(index: index, text: index == 0 ? "现在" : CYFormat.hourShort(hourlyItems[index].datetime))
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("24 小时 AQI 趋势")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(CYTheme.secondaryText)
                    Spacer()
                    if let index = selectedIndex, index >= 0, index < hourlyItems.count {
                        Text("\(CYFormat.hourDateTime(hourlyItems[index].datetime)) · \(Int(values[index].rounded()))")
                            .font(.caption2)
                            .foregroundStyle(CYTheme.secondaryText)
                            .monospacedDigit()
                    } else {
                        Text("按住左右滑动")
                            .font(.caption2)
                            .foregroundStyle(CYTheme.tertiaryText)
                    }
                }
                InteractiveLineChart(
                    values: values,
                    labels: labels,
                    tint: levelColor,
                    valueFormatter: { "\(Int($0.rounded()))" },
                    showsBubble: true,
                    leadingInset: 34,
                    bubbleTitle: { index in
                        guard index >= 0, index < hourlyItems.count else { return "" }
                        return CYFormat.hourShort(hourlyItems[index].datetime)
                    },
                    selectedIndex: $selectedIndex
                )
                .frame(height: 170)
            }
            .padding(.top, 4)
        }
    }

    private func pollutantCard(_ title: String, _ value: Double?, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(CYTheme.secondaryText)
            Text(pollutantValue(value))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title) \(pollutantValue(value)) \(unit)")
    }

    private func pollutantValue(_ value: Double?) -> String {
        guard let value else { return "--" }
        if value >= 10 {
            return String(Int(value.rounded()))
        }
        return String(format: "%.1f", value)
    }
}

struct AQIScaleBar: View {
    let value: Double?

    private let colors: [Color] = [
        Color.cyHex("34C759"),
        Color.cyHex("FFCC00"),
        Color.cyHex("FF9500"),
        Color.cyHex("FF3B30"),
        Color.cyHex("AF52DE"),
        Color.cyHex("8B0000")
    ]

    /// 国标 AQI 分段断点：每段颜色对应的数值跨度不同，
    /// 因此色带宽度按真实数值跨度成比例绘制，指示点也按 0–500 线性定位。
    private let breakpoints: [Double] = [0, 50, 100, 150, 200, 300, 500]

    private func fraction(_ raw: Double?) -> CGFloat {
        guard let raw else { return 0 }
        let clamped = min(max(raw, 0), 500)
        return CGFloat(clamped / 500)
    }

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            ZStack(alignment: .leading) {
                Canvas { context, size in
                    let gap: CGFloat = 2
                    let totalGap = gap * CGFloat(colors.count - 1)
                    let available = max(size.width - totalGap, 1)
                    guard let first = breakpoints.first, let last = breakpoints.last, last > first else { return }
                    let totalSpan = last - first
                    let barHeight: CGFloat = 6
                    let y = (size.height - barHeight) / 2
                    var x: CGFloat = 0
                    for index in 0..<colors.count {
                        let span = breakpoints[index + 1] - breakpoints[index]
                        let segmentWidth = available * CGFloat(span / totalSpan)
                        let rect = CGRect(x: x, y: y, width: segmentWidth, height: barHeight)
                        let path = Path(roundedRect: rect, cornerRadius: barHeight / 2)
                        context.fill(path, with: .color(colors[index].opacity(0.88)))
                        x += segmentWidth + gap
                    }
                }
                Circle()
                    .fill(CYTheme.cardBackground)
                    .frame(width: 12, height: 12)
                    .overlay(Circle().stroke(Color.primary.opacity(0.5), lineWidth: 2))
                    .offset(x: max(0, min(width - 12, width * fraction(value) - 6)))
            }
            .frame(height: 12)
        }
        .frame(height: 12)
        .accessibilityHidden(true)
    }
}