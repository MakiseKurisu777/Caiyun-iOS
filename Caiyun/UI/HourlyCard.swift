import SwiftUI
import Foundation

struct HourlyCard: View {
    let hourly: CYHourly?
    var cityName: String? = nil

    @EnvironmentObject private var settings: AppSettings
    @State private var showDetail = false
    @State private var selectedIndex: Int? = 0

    /// 卡片内可滑动查看 48 小时；首屏仍是一屏 24 小时，与原来一致。
    private var points: [HourlyPoint] {
        Array((hourly?.hourlyPoints ?? []).prefix(48))
    }

    private var chartValues: [Double] {
        var last: Double = 0
        return points.map { point in
            if let temperature = point.temperature {
                last = settings.temperatureNumber(temperature)
            }
            return last
        }
    }

    private var chartLabels: [ChartLabel] {
        guard !points.isEmpty else { return [] }
        return stride(from: 0, to: points.count, by: 6).map { index in
            let text: String
            if index == 0 {
                text = "现在"
            } else if points[index].hour == 0 {
                text = points[index].shortDate
            } else {
                text = points[index].shortHour
            }
            return ChartLabel(index: index, text: text)
        }
    }

    private var enabledFields: [HourlyCardField] {
        HourlyCardField.allCases.filter { settings.hourlyFields.contains($0) }
    }

    var body: some View {
        if !points.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    SectionTitle(title: "逐小时预报", systemImage: "clock")
                    Spacer()
                    CardHeaderButton(title: "趋势") {
                        showDetail = true
                    }
                    .accessibilityLabel("查看逐小时趋势与详情")

                    Menu {
                        Section("显示内容") {
                            ForEach(HourlyCardField.allCases) { field in
                                Button {
                                    settings.setHourlyField(field, enabled: !settings.hourlyFields.contains(field))
                                } label: {
                                    Label(field.title, systemImage: settings.hourlyFields.contains(field) ? "checkmark" : "")
                                }
                            }
                        }
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(CYTheme.accent)
                            .frame(width: 36, height: 36)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("自定义逐小时预报显示内容")
                }

                ScrollableTrendChart(
                    values: chartValues,
                    labels: chartLabels,
                    tint: Color(red: 0.99, green: 0.58, blue: 0.18),
                    visibleCount: 24,
                    axisWidth: 34,
                    valueFormatter: { "\(Int($0.rounded()))°" },
                    showsBubble: true,
                    bubbleTitle: { index in
                        guard index >= 0, index < points.count else { return "" }
                        return "\(points[index].detailTime) \(SkyconStyle.name(points[index].skycon))"
                    },
                    bubbleExtra: { index in
                        guard index >= 0, index < points.count,
                              let probability = points[index].precipitationProbability, probability > 0 else { return "" }
                        return "\(Int(probability.rounded()))%"
                    },
                    selectedIndex: $selectedIndex
                )
                .frame(height: 196)

                ScrollViewReader { columnProxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(points) { point in
                                hourColumn(point)
                            }
                        }
                        .padding(.horizontal, 2)
                    }
                    .onChange(of: selectedIndex) { _, newValue in
                        guard let newValue, newValue >= 0, newValue < points.count else { return }
                        withAnimation(.easeOut(duration: 0.2)) {
                            columnProxy.scrollTo(newValue, anchor: .center)
                        }
                    }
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
        }
    }

    private func hourColumn(_ point: HourlyPoint) -> some View {
        let selected = selectedIndex == point.id
        let fields = enabledFields
        return Button {
            withAnimation(.easeInOut(duration: 0.15)) {
                selectedIndex = point.id
            }
        } label: {
            VStack(spacing: 5) {
                Text(columnTime(point))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(CYTheme.secondaryText)
                    .lineLimit(1)
                WeatherIcon(
                    code: point.skycon,
                    isNight: SkyconStyle.isNight(datetime: point.datetime),
                    size: 26
                )
                .frame(height: 26)
                Text(settings.temperature(point.temperature))
                    .font(.body.weight(.semibold))
                    .monospacedDigit()
                ForEach(Array(fields.enumerated()), id: \.offset) { _, field in
                    let line = fieldLine(point, field: field)
                    Text(line.text.isEmpty ? " " : line.text)
                        .font(.caption2)
                        .foregroundStyle(line.color)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .frame(height: 15)
                }
            }
            .frame(width: 56)
            .padding(.vertical, 6)
            .background(
                selected ? Color.primary.opacity(0.06) : Color.clear,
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
