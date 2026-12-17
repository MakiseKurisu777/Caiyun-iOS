import SwiftUI

struct SunDay: Identifiable {
    let id: String
    let label: String
    let shortDate: String
    let sunrise: String?
    let sunset: String?

    var sunriseMinutes: Int? { SunMath.minutes(from: sunrise) }
    var sunsetMinutes: Int? { SunMath.minutes(from: sunset) }

    var dayLengthMinutes: Int? {
        guard let rise = sunriseMinutes, let set = sunsetMinutes else { return nil }
        let length = set - rise
        return length > 0 ? length : length + 24 * 60
    }
}

enum SunMath {
    static func minutes(from text: String?) -> Int? {
        guard let text, !text.isEmpty else { return nil }
        let parts = text.split(separator: ":")
        guard parts.count >= 2, let hour = Int(parts[0]), let minute = Int(parts[1]) else { return nil }
        return hour * 60 + minute
    }

    static func durationText(_ minutes: Int?) -> String {
        guard let minutes else { return "--" }
        let hours = minutes / 60
        let mins = minutes % 60
        if hours == 0 { return "\(mins) 分钟" }
        if mins == 0 { return "\(hours) 小时" }
        return "\(hours) 小时 \(mins) 分钟"
    }

    static func currentMinutes() -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = CYFormat.shanghai
        let comps = calendar.dateComponents([.hour, .minute], from: Date())
        return (comps.hour ?? 0) * 60 + (comps.minute ?? 0)
    }

    static func days(from daily: CYDaily?) -> [SunDay] {
        (daily?.astro ?? []).map { item in
            let key = String(item.date.prefix(10))
            return SunDay(
                id: key.isEmpty ? UUID().uuidString : key,
                label: CYFormat.dayLabel(item.date),
                shortDate: CYFormat.shortDate(item.date),
                sunrise: item.sunrise?.time,
                sunset: item.sunset?.time
            )
        }
    }
}

struct SunCard: View {
    let daily: CYDaily?
    var cityName: String? = nil
    @EnvironmentObject private var settings: AppSettings
    @State private var showDetail = false

    private var days: [SunDay] { SunMath.days(from: daily) }

    private var today: SunDay? { days.first }

    private var progress: Double {
        guard let today, let rise = today.sunriseMinutes, let set = today.sunsetMinutes, set > rise else { return 0 }
        let now = SunMath.currentMinutes()
        return min(max(Double(now - rise) / Double(set - rise), 0), 1)
    }

    var body: some View {
        if let today {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 2) {
                    SectionTitle(title: "日出日落", systemImage: "sunrise")
                    Spacer()
                    Menu {
                        ForEach(CardDetailStyle.allCases, id: \.self) { style in
                            Button {
                                withAnimation(.snappy(duration: 0.25)) {
                                    settings.sunCardStyle = style
                                }
                            } label: {
                                Label(style.title, systemImage: settings.sunCardStyle == style ? "checkmark" : style.iconName)
                            }
                        }
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(CYTheme.accent)
                            .frame(width: 34, height: 34)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("切换日出日落卡片样式")
                    CardHeaderButton(title: "详情") {
                        showDetail = true
                    }
                    .accessibilityLabel("查看日出日落详情")
                }

                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 3) {
                        Label("日出", systemImage: "sunrise.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                        Text(today.sunrise ?? "--")
                            .font(.title3.weight(.semibold))
                            .monospacedDigit()
                    }
                    Spacer(minLength: 8)
                    VStack(spacing: 3) {
                        Text("日照时长")
                            .font(.caption2)
                            .foregroundStyle(CYTheme.secondaryText)
                        Text(SunMath.durationText(today.dayLengthMinutes))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                    }
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 3) {
                        Label("日落", systemImage: "sunset.fill")
                            .font(.caption)
                            .foregroundStyle(.indigo)
                        Text(today.sunset ?? "--")
                            .font(.title3.weight(.semibold))
                            .monospacedDigit()
                    }
                }

                if today.dayLengthMinutes != nil {
                    GeometryReader { geo in
                        let width = geo.size.width
                        let x = max(11, min(width - 11, width * progress))
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.primary.opacity(0.08))
                                .frame(height: 6)
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [Color.orange.opacity(0.85), Color(red: 0.95, green: 0.78, blue: 0.35), Color.indigo.opacity(0.75)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: max(width * progress, 6), height: 6)
                            Image(systemName: "sun.max.fill")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.orange)
                                .frame(width: 22, height: 22)
                                .background(Circle().fill(CYTheme.cardBackground))
                                .overlay(
                                    Circle()
                                        .strokeBorder(Color.orange.opacity(0.25), lineWidth: 1)
                                )
                                .shadow(color: Color.black.opacity(0.10), radius: 3, x: 0, y: 1)
                                .offset(x: x - 11)
                        }
                        .frame(height: 24)
                    }
                    .frame(height: 24)
                } else {
                    Text("暂无完整的日出日落时间")
                        .font(.caption)
                        .foregroundStyle(CYTheme.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if settings.sunCardStyle == .detailed, days.count > 1 {
                    Divider()
                        .opacity(0.5)
                    HStack(spacing: 8) {
                        ForEach(Array(days.prefix(3).enumerated()), id: \.element.id) { index, day in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(index == 0 ? "今天" : day.label)
                                    .font(.caption.weight(.semibold))
                                HStack(spacing: 4) {
                                    Image(systemName: "sunrise.fill")
                                        .font(.system(size: 9))
                                        .foregroundStyle(.orange)
                                    Text(day.sunrise ?? "--")
                                        .monospacedDigit()
                                }
                                HStack(spacing: 4) {
                                    Image(systemName: "sunset.fill")
                                        .font(.system(size: 9))
                                        .foregroundStyle(.indigo)
                                    Text(day.sunset ?? "--")
                                        .monospacedDigit()
                                }
                            }
                            .font(.caption2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(8)
                            .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                }
            }
            .cyCard(padding: 14)
            .sheet(isPresented: $showDetail) {
                SunDetailView(days: days, cityName: cityName)
                    .presentationDragIndicator(.visible)
            }
        }
    }
}

struct SunDetailView: View {
    let days: [SunDay]
    let cityName: String?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if let today = days.first {
                        todaySummary(today)
                    }
                    if days.isEmpty {
                        ContentUnavailableView("暂无日出日落数据", systemImage: "sunrise")
                            .padding(.top, 60)
                    } else {
                        forecastCard
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(CYTheme.pageBackground.ignoresSafeArea())
            .navigationTitle(cityName.map { "\($0) · 日出日落" } ?? "日出日落")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func todaySummary(_ day: SunDay) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "\(day.label) \(day.shortDate)", systemImage: "sun.max")
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("日出")
                        .font(.caption)
                        .foregroundStyle(CYTheme.secondaryText)
                    Text(day.sunrise ?? "--")
                        .font(.system(size: 32, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.orange)
                }
                Spacer(minLength: 8)
                VStack(spacing: 3) {
                    Text("日照时长")
                        .font(.caption)
                        .foregroundStyle(CYTheme.secondaryText)
                    Text(SunMath.durationText(day.dayLengthMinutes))
                        .font(.headline)
                        .monospacedDigit()
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 3) {
                    Text("日落")
                        .font(.caption)
                        .foregroundStyle(CYTheme.secondaryText)
                    Text(day.sunset ?? "--")
                        .font(.system(size: 32, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.indigo)
                }
            }
        }
        .cyCard()
    }

    private var forecastCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "未来 \(min(days.count, 15)) 天", systemImage: "calendar")
            ForEach(Array(days.prefix(15).enumerated()), id: \.element.id) { index, day in
                if index > 0 {
                    Divider()
                        .opacity(0.5)
                }
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(day.label)
                                .font(.subheadline.weight(.medium))
                            Text(day.shortDate)
                                .font(.caption2)
                                .foregroundStyle(CYTheme.tertiaryText)
                        }
                        .frame(width: 52, alignment: .leading)
                        HStack(spacing: 4) {
                            Image(systemName: "sunrise.fill")
                                .font(.caption2)
                                .foregroundStyle(.orange)
                            Text(day.sunrise ?? "--")
                                .monospacedDigit()
                        }
                        .font(.subheadline)
                        .frame(width: 64, alignment: .leading)
                        Spacer(minLength: 4)
                        Text(SunMath.durationText(day.dayLengthMinutes))
                            .font(.caption)
                            .foregroundStyle(CYTheme.secondaryText)
                            .monospacedDigit()
                        Spacer(minLength: 4)
                        HStack(spacing: 4) {
                            Image(systemName: "sunset.fill")
                                .font(.caption2)
                                .foregroundStyle(.indigo)
                            Text(day.sunset ?? "--")
                                .monospacedDigit()
                        }
                        .font(.subheadline)
                        .frame(width: 64, alignment: .trailing)
                    }
                    .frame(minHeight: 36)

                    if let length = day.dayLengthMinutes {
                        dayLengthBar(length)
                    }
                }
            }
        }
        .cyCard()
    }

    private var maxDayLengthMinutes: Int {
        days.compactMap { $0.dayLengthMinutes }.max() ?? 1
    }

    private func dayLengthBar(_ minutes: Int) -> some View {
        let ratio = min(max(Double(minutes) / Double(max(maxDayLengthMinutes, 1)), 0), 1)
        return GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.06))
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [Color.orange.opacity(0.85), Color.indigo.opacity(0.7)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(geo.size.width * CGFloat(ratio), 6))
            }
        }
        .frame(height: 4)
        .accessibilityHidden(true)
    }
}