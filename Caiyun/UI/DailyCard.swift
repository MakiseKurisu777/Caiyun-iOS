import SwiftUI

struct DailyCard: View {
    let daily: CYDaily?
    var cityName: String? = nil
    var currentTemperature: Double? = nil

    @EnvironmentObject private var settings: AppSettings
    @State private var showAll = false
    @State private var selectedDay: DailyPoint?

    private var allRows: [DailyPoint] {
        daily?.dailyPoints(limit: 15) ?? []
    }

    private var rows: [DailyPoint] {
        showAll ? allRows : Array(allRows.prefix(7))
    }

    private var globalMin: Double {
        allRows.map(\.min).min() ?? 0
    }

    private var globalMax: Double {
        allRows.map(\.max).max() ?? 1
    }

    var body: some View {
        if !allRows.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    SectionTitle(title: showAll ? "15 天预报" : "7 天预报", systemImage: "calendar")
                    Spacer()
                    Menu {
                        Section("显示内容") {
                            ForEach(DailyRowField.allCases) { field in
                                Button {
                                    settings.setDailyField(field, enabled: !settings.dailyFields.contains(field))
                                } label: {
                                    Label(field.title, systemImage: settings.dailyFields.contains(field) ? "checkmark.circle.fill" : "circle")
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
                    .accessibilityLabel("自定义逐日预报显示内容")
                }
                .padding(.bottom, 4)

                ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                    if index > 0 {
                        Divider()
                            .opacity(0.5)
                    }
                    dayRow(row)
                }

                if allRows.count > 7 {
                    Divider()
                        .opacity(0.5)
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showAll.toggle()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(showAll ? "收起至 7 天" : "展开 15 天预报（还有 \(allRows.count - 7) 天）")
                            Spacer(minLength: 4)
                            Image(systemName: showAll ? "chevron.up" : "chevron.down")
                                .font(.caption.weight(.semibold))
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(CYTheme.accent)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(CYTheme.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(CardPressStyle(scale: 0.98))
                    .accessibilityLabel(showAll ? "收起至 7 天预报" : "展开 15 天预报")
                }
            }
            .cyCard()
            .sheet(item: $selectedDay) { day in
                DailyDetailView(day: day, daily: daily, cityName: cityName)
                    .environmentObject(settings)
                    .presentationDragIndicator(.visible)
            }
        }
    }

    private func dayRow(_ row: DailyPoint) -> some View {
        Button {
            selectedDay = row
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(row.label)
                            .font(.body.weight(.medium))
                            .foregroundStyle(.primary)
                        Text(row.shortDate)
                            .font(.caption2)
                            .foregroundStyle(CYTheme.tertiaryText)
                    }
                    .frame(width: 46, alignment: .leading)

                    VStack(spacing: 2) {
                        WeatherIcon(code: row.skycon, size: 24)
                            .frame(height: 24)
                        Text(SkyconStyle.name(row.skycon))
                            .font(.system(size: 9))
                            .foregroundStyle(CYTheme.secondaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .frame(width: 42)

                    Text(settings.temperature(row.min))
                        .font(.subheadline)
                        .foregroundStyle(CYTheme.secondaryText)
                        .monospacedDigit()
                        .frame(width: 32, alignment: .trailing)

                    TempRangeBar(
                        low: row.min,
                        high: row.max,
                        globalLow: globalMin,
                        globalHigh: globalMax,
                        current: row.label == "今天" ? currentTemperature : nil
                    )
                        .frame(height: 6)

                    Text(settings.temperature(row.max))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                        .monospacedDigit()
                        .frame(width: 34, alignment: .trailing)

                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(CYTheme.tertiaryText)
                }
                .frame(minHeight: 42)

                let summary = summaryText(row)
                if !summary.isEmpty {
                    Text(summary)
                        .font(.caption2)
                        .foregroundStyle(CYTheme.secondaryText)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.leading, 54)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(CardPressStyle(scale: 0.99))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(row.label) \(SkyconStyle.name(row.skycon)) 最低 \(settings.temperature(row.min)) 最高 \(settings.temperature(row.max))")
        .accessibilityHint("轻点查看当日详细天气")
    }

    private func summaryText(_ row: DailyPoint) -> String {
        var parts: [String] = []
        for field in DailyRowField.allCases where settings.dailyFields.contains(field) {
            switch field {
            case .humidity:
                if let humidity = row.humidity, !parts.contains(where: { $0.hasPrefix("湿度") }) {
                    parts.append("湿度 \(CYFormat.percent(humidity))")
                }
            case .wind:
                if let speed = row.windSpeed {
                    let direction = CYFormat.windDirection(row.windDirection)
                    let speedText = settings.windSpeed(speed)
                    parts.append(direction.isEmpty ? "风 \(speedText)" : "\(direction) \(speedText)")
                }
            case .aqi:
                if let aqi = row.aqi {
                    parts.append("AQI \(Int(aqi.rounded())) \(CYFormat.aqiLevel(aqi))")
                }
            case .sun:
                if let sunrise = row.sunrise, let sunset = row.sunset {
                    parts.append("日出 \(sunrise) · 日落 \(sunset)")
                }
            }
        }
        return parts.joined(separator: " · ")
    }
}

struct TempRangeBar: View {
    let low: Double
    let high: Double
    let globalLow: Double
    let globalHigh: Double
    var current: Double? = nil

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
                // 与 Apple 天气一致：今天的温度条上用白点标出当前温度。
                if let current, current >= low, current <= high {
                    let daySpan = max(high - low, 0.1)
                    let dotX = offsetX + barWidth * CGFloat((current - low) / daySpan)
                    Circle()
                        .fill(Color.white)
                        .frame(width: 6, height: 6)
                        .overlay(Circle().stroke(Color.black.opacity(0.45), lineWidth: 1.5))
                        .offset(x: min(max(dotX - 3, 0), max(width - 6, 0)))
                }
            }
        }
    }
}