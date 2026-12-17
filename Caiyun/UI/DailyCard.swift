import SwiftUI

struct DailyCard: View {
    let daily: CYDaily?
    @State private var expandedID: String?

    private struct DayRow: Identifiable {
        let id: String
        let date: String
        let label: String
        let shortDate: String
        let skycon: String?
        let min: Double
        let max: Double
        let precipitation: Double?
        let humidity: Double?
        let windSpeed: Double?
        let windDirection: Double?
        let aqi: Double?
        let sunrise: String?
        let sunset: String?
    }

    private var rows: [DayRow] {
        guard let daily, let temperatures = daily.temperature, !temperatures.isEmpty else { return [] }
        return temperatures.prefix(15).compactMap { item -> DayRow? in
            let date = item.date
            let dayKey = String(date.prefix(10))
            let low = item.min ?? item.avg
            let high = item.max ?? item.avg
            guard let low, let high else { return nil }
            let skycon = daily.skycon?.first(where: { String($0.date.prefix(10)) == dayKey })?.value
            let precipitation = daily.precipitation?.first(where: { String($0.date.prefix(10)) == dayKey })?.avg
            let humidity = daily.humidity?.first(where: { String($0.date.prefix(10)) == dayKey })?.avg
            let wind = daily.wind?.first(where: { String($0.date.prefix(10)) == dayKey })?.avg
            let aqi = daily.airQuality?.aqi?.first(where: { String($0.date.prefix(10)) == dayKey })?.avg?.chn
            let astro = daily.astro?.first(where: { String($0.date.prefix(10)) == dayKey })
            return DayRow(
                id: dayKey,
                date: date,
                label: CYFormat.dayLabel(date),
                shortDate: CYFormat.shortDate(date),
                skycon: skycon,
                min: low,
                max: high,
                precipitation: precipitation,
                humidity: humidity,
                windSpeed: wind?.speed,
                windDirection: wind?.direction,
                aqi: aqi,
                sunrise: astro?.sunrise?.time,
                sunset: astro?.sunset?.time
            )
        }
    }

    private var globalMin: Double {
        rows.map(\.min).min() ?? 0
    }

    private var globalMax: Double {
        rows.map(\.max).max() ?? 1
    }

    var body: some View {
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                SectionTitle(title: "15 天预报", systemImage: "calendar")
                    .padding(.bottom, 4)

                ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                    if index > 0 {
                        Divider()
                            .opacity(0.5)
                    }
                    daySection(row)
                }
            }
            .cyCard()
        }
    }

    @ViewBuilder
    private func daySection(_ row: DayRow) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                expandedID = (expandedID == row.id) ? nil : row.id
            }
        } label: {
            VStack(spacing: 8) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(row.label)
                            .font(.body.weight(.medium))
                            .foregroundStyle(.primary)
                        Text(row.shortDate)
                            .font(.caption2)
                            .foregroundStyle(CYTheme.tertiaryText)
                    }
                    .frame(width: 52, alignment: .leading)

                    Image(systemName: SkyconStyle.symbol(row.skycon))
                        .symbolRenderingMode(.hierarchical)
                        .font(.body)
                        .foregroundStyle(SkyconStyle.tint(row.skycon))
                        .frame(width: 26)

                    Text(CYFormat.temp(row.min))
                        .font(.subheadline)
                        .foregroundStyle(CYTheme.secondaryText)
                        .monospacedDigit()
                        .frame(width: 34, alignment: .trailing)

                    TempRangeBar(low: row.min, high: row.max, globalLow: globalMin, globalHigh: globalMax)
                        .frame(height: 6)

                    Text(CYFormat.temp(row.max))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                        .monospacedDigit()
                        .frame(width: 36, alignment: .trailing)
                }
                .frame(minHeight: 36)

                if expandedID == row.id {
                    detailGrid(row)
                        .transition(.opacity)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(row.label) \(SkyconStyle.name(row.skycon)) 最低 \(CYFormat.temp(row.min)) 最高 \(CYFormat.temp(row.max))")
        .accessibilityHint("轻点展开或收起当日详情")
        .accessibilityValue(expandedID == row.id ? "已展开" : "已收起")
    }

    private func detailGrid(_ row: DayRow) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
            SmallInfoCell(title: "降水量", value: precipitationText(row))
            SmallInfoCell(title: "湿度", value: CYFormat.percent(row.humidity))
            SmallInfoCell(title: "风", value: windText(row))
            SmallInfoCell(title: "空气质量", value: aqiText(row))
            SmallInfoCell(title: "日出", value: row.sunrise ?? "--")
            SmallInfoCell(title: "日落", value: row.sunset ?? "--")
        }
    }

    private func precipitationText(_ row: DayRow) -> String {
        guard let value = row.precipitation else { return "--" }
        return String(format: "%.1f mm", value)
    }

    private func windText(_ row: DayRow) -> String {
        guard let speed = row.windSpeed else { return "--" }
        let direction = CYFormat.windDirection(row.windDirection)
        if direction.isEmpty {
            return "\(Int(speed.rounded())) km/h"
        }
        return "\(direction) \(Int(speed.rounded())) km/h"
    }

    private func aqiText(_ row: DayRow) -> String {
        guard let aqi = row.aqi else { return "--" }
        return "\(Int(aqi.rounded())) \(CYFormat.aqiLevel(aqi))"
    }
}

struct TempRangeBar: View {
    let low: Double
    let high: Double
    let globalLow: Double
    let globalHigh: Double

    var body: some View {
        GeometryReader { geo in
            let span = max(globalHigh - globalLow, 0.1)
            let width = geo.size.width
            let rawStart = CGFloat((low - globalLow) / span) * width
            let rawWidth = CGFloat((high - low) / span) * width
            let barWidth = min(max(rawWidth, 8), width)
            let offsetX = min(max(rawStart, 0), max(width - barWidth, 0))

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.08))
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.36, green: 0.64, blue: 0.98), Color(red: 0.99, green: 0.72, blue: 0.28)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: barWidth)
                    .offset(x: offsetX)
            }
        }
    }
}