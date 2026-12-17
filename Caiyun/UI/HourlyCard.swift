import SwiftUI
import Foundation

struct HourlyCard: View {
    let hourly: CYHourly?
    var cityName: String? = nil

    @EnvironmentObject private var settings: AppSettings
    @State private var showDetail = false
    @State private var selectedIndex: Int? = 0

    private var points: [HourlyPoint] {
        Array((hourly?.hourlyPoints ?? []).prefix(24))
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
            ChartLabel(index: index, text: index == 0 ? "现在" : points[index].shortHour)
        }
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
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    SectionTitle(title: "逐小时预报", systemImage: "clock")
                    Spacer()
                    Button {
                        showDetail = true
                    } label: {
                        HStack(spacing: 3) {
                            Text("趋势")
                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.semibold))
                        }
                        .font(.caption.weight(.semibold))
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                    }
                    .accessibilityLabel("查看逐小时趋势与详情")

                    Menu {
                        Button {
                            showDetail = true
                        } label: {
                            Label("打开趋势与详情", systemImage: "chart.xyaxis.line")
                        }
                        Divider()
                        ForEach(HourlyCardField.allCases) { field in
                            Button {
                                settings.setHourlyField(field, enabled: !settings.hourlyFields.contains(field))
                            } label: {
                                Label(
                                    field.title,
                                    systemImage: settings.hourlyFields.contains(field) ? "checkmark.circle.fill" : "circle"
                                )
                            }
                        }
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.footnote.weight(.semibold))
                            .padding(.vertical, 4)
                            .padding(.leading, 4)
                    }
                    .accessibilityLabel("自定义逐小时预报显示内容")
                }

                if let selectedPoint {
                    HStack(spacing: 6) {
                        Image(systemName: SkyconStyle.symbol(selectedPoint.skycon))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(SkyconStyle.tint(selectedPoint.skycon))
                        Text(selectedPoint.detailTime)
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                        Text(SkyconStyle.name(selectedPoint.skycon))
                            .font(.caption)
                            .foregroundStyle(CYTheme.secondaryText)
                        Spacer(minLength: 4)
                        Text(settings.temperature(selectedPoint.temperature))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                        if let probability = selectedPoint.precipitationProbability, probability > 0 {
                            Text("\(Int(probability.rounded()))%")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.blue)
                                .monospacedDigit()
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                InteractiveLineChart(
                    values: chartValues,
                    labels: chartLabels,
                    tint: Color(red: 0.99, green: 0.58, blue: 0.18),
                    valueFormatter: { "\(Int($0.rounded()))°" },
                    showsBubble: true,
                    leadingInset: 34,
                    bubbleTitle: { index in
                        guard index >= 0, index < points.count else { return "" }
                        return points[index].detailTime
                    },
                    selectedIndex: $selectedIndex
                )
                .frame(height: 190)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(points) { point in
                            hourColumn(point)
                        }
                    }
                    .padding(.horizontal, 2)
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
                Text(point.timeLabel)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(CYTheme.secondaryText)
                    .lineLimit(1)
                Image(systemName: SkyconStyle.symbol(point.skycon))
                    .symbolRenderingMode(.hierarchical)
                    .font(.title3)
                    .foregroundStyle(SkyconStyle.tint(point.skycon))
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
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(point.detailTime) \(SkyconStyle.name(point.skycon)) \(settings.temperature(point.temperature))")
        .accessibilityAddTraits(selected ? .isSelected : [])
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