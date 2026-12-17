import SwiftUI
import Foundation

struct HourlyCard: View {
    let hourly: CYHourly?
    var cityName: String? = nil

    @EnvironmentObject private var settings: AppSettings
    @State private var showDetail = false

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

    var body: some View {
        if !points.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    SectionTitle(title: "逐小时预报", systemImage: "clock")
                    Spacer()
                    Button {
                        showDetail = true
                    } label: {
                        HStack(spacing: 3) {
                            Text("趋势与详情")
                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.semibold))
                        }
                        .font(.caption.weight(.semibold))
                        .padding(.vertical, 4)
                        .padding(.leading, 6)
                        .contentShape(Rectangle())
                    }
                    .accessibilityLabel("查看逐小时趋势与详情")
                }

                if points.count > 1 {
                    MiniCurveChart(
                        values: chartValues,
                        labels: chartLabels,
                        tint: Color(red: 0.99, green: 0.58, blue: 0.18),
                        valueFormatter: { "\(Int($0.rounded()))°" },
                        chartHeight: 82
                    )
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 18) {
                        ForEach(points) { point in
                            VStack(spacing: 8) {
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
                                Group {
                                    if let precipitation = point.precipitation, precipitation > 0.01 {
                                        Text(String(format: "%.1f", precipitation))
                                            .foregroundStyle(.blue)
                                    } else {
                                        Text(" ")
                                    }
                                }
                                .font(.caption2)
                                .monospacedDigit()
                            }
                            .frame(width: 44)
                            .accessibilityElement(children: .combine)
                            .accessibilityLabel("\(point.detailTime) \(SkyconStyle.name(point.skycon)) \(settings.temperature(point.temperature))")
                        }
                    }
                    .padding(.horizontal, 2)
                }
            }
            .cyCard()
            .sheet(isPresented: $showDetail) {
                HourlyDetailView(cityName: cityName, hourly: hourly)
                    .environmentObject(settings)
            }
        }
    }
}