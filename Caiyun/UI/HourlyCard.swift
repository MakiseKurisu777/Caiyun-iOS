import SwiftUI
import Foundation

struct HourlyCard: View {
    let hourly: CYHourly?

    private struct HourItem: Identifiable {
        let id: Int
        let time: String
        let temperature: Double?
        let skycon: String?
        let precipitation: Double?
    }

    private var items: [HourItem] {
        guard let hourly else { return [] }
        let temperatures = hourly.temperature ?? []
        let skycons = hourly.skycon ?? []
        let precipitations = hourly.precipitation ?? []
        let count = min(24, max(temperatures.count, skycons.count))
        guard count > 0 else { return [] }

        var result: [HourItem] = []
        for index in 0..<count {
            let datetime: String
            if index < temperatures.count {
                datetime = temperatures[index].datetime
            } else if index < skycons.count {
                datetime = skycons[index].datetime
            } else {
                datetime = ""
            }
            let temp = index < temperatures.count ? temperatures[index].value : nil
            let sky = index < skycons.count ? skycons[index].value : nil
            let precip = index < precipitations.count ? precipitations[index].value : nil
            result.append(
                HourItem(
                    id: index,
                    time: CYFormat.hourLabel(datetime, isFirst: index == 0),
                    temperature: temp,
                    skycon: sky,
                    precipitation: precip
                )
            )
        }
        return result
    }

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "逐小时预报", systemImage: "clock")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 18) {
                        ForEach(items) { item in
                            VStack(spacing: 8) {
                                Text(item.time)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(CYTheme.secondaryText)
                                    .lineLimit(1)
                                Image(systemName: SkyconStyle.symbol(item.skycon))
                                    .symbolRenderingMode(.hierarchical)
                                    .font(.title3)
                                    .foregroundStyle(SkyconStyle.tint(item.skycon))
                                    .frame(height: 26)
                                Text(CYFormat.temp(item.temperature))
                                    .font(.body.weight(.semibold))
                                    .monospacedDigit()
                                Group {
                                    if let precipitation = item.precipitation, precipitation > 0.01 {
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
                            .accessibilityLabel("\(item.time) \(SkyconStyle.name(item.skycon)) \(CYFormat.temp(item.temperature))")
                        }
                    }
                    .padding(.horizontal, 2)
                }
            }
            .cyCard()
        }
    }
}