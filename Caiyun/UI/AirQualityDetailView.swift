import SwiftUI

struct AirQualityDetailView: View {
    let air: CYAirQuality?
    let hourly: CYHourlyAirQuality?
    let cityName: String?

    @Environment(\.dismiss) private var dismiss
    @State private var metric: AQIHourlyMetric = .aqi
    @State private var selectedIndex: Int? = 0

    enum AQIHourlyMetric: String, CaseIterable, Identifiable {
        case aqi, pm25

        var id: String { rawValue }
        var title: String { self == .aqi ? "AQI" : "PM2.5" }
        var symbol: String { self == .aqi ? "aqi.medium" : "smoke.fill" }
    }

    private var aqi: Double? { air?.aqi?.chn }
    private var usa: Double? { air?.aqi?.usa }

    private var levelText: String {
        if let chn = air?.description?.chn, !chn.isEmpty { return chn }
        return CYFormat.aqiLevel(aqi)
    }

    private var levelColor: Color {
        Color.cyHex(CYFormat.aqiColorHex(aqi))
    }

    private var series: [(datetime: String, value: Double)] {
        switch metric {
        case .aqi:
            return Array((hourly?.aqi ?? []).prefix(24)).compactMap { item in
                guard let value = item.value.chn else { return nil }
                return (item.datetime, value)
            }
        case .pm25:
            return Array((hourly?.pm25 ?? []).prefix(24)).map { item in
                (item.datetime, item.value)
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    overviewCard
                    adviceCard
                    hourlyCard
                    pollutantsCard
                    Text("空气质量数据来自彩云天气，健康建议仅供参考；污染物单位为 μg/m³，CO 为 mg/m³。")
                        .font(.caption2)
                        .foregroundStyle(CYTheme.tertiaryText)
                        .padding(.vertical, 4)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(CYTheme.pageBackground.ignoresSafeArea())
            .navigationTitle(cityName.map { "\($0) · 空气质量" } ?? "空气质量")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private var overviewCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(aqi.map { String(Int($0.rounded())) } ?? "--")
                    .font(.system(size: 54, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(levelColor)
                VStack(alignment: .leading, spacing: 3) {
                    Text(levelText)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(levelColor)
                    Text("国标 AQI")
                        .font(.caption)
                        .foregroundStyle(CYTheme.secondaryText)
                }
                Spacer(minLength: 0)
                if let usa {
                    VStack(alignment: .trailing, spacing: 3) {
                        Text("\(Int(usa.rounded()))")
                            .font(.title3.weight(.semibold))
                            .monospacedDigit()
                        Text("美标 AQI · \(CYFormat.aqiLevel(usa))")
                            .font(.caption2)
                            .foregroundStyle(CYTheme.secondaryText)
                    }
                }
            }
            AQIScaleBar(value: aqi)
            HStack(spacing: 8) {
                SmallInfoCell(title: "国标 AQI", value: aqi.map { "\(Int($0.rounded())) \(CYFormat.aqiLevel($0))" } ?? "--")
                SmallInfoCell(title: "美标 AQI", value: usa.map { "\(Int($0.rounded())) \(CYFormat.aqiLevel($0))" } ?? "--")
            }
        }
        .cyCard()
    }

    private var adviceCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "heart.text.square.fill")
                    .foregroundStyle(levelColor)
                Text("健康建议")
                    .font(.headline)
            }
            Text(adviceText)
                .font(.subheadline)
                .foregroundStyle(CYTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(levelColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var adviceText: String {
        guard let aqi else { return "暂无实时空气质量数据。" }
        switch aqi {
        case ...50: return "空气质量令人满意，基本无空气污染，各类人群可正常进行户外活动。"
        case ...100: return "空气质量可接受，极少数异常敏感人群应减少长时间、高强度的户外活动。"
        case ...150: return "轻度污染，儿童、老年人及心脏病、呼吸系统疾病患者应减少长时间、高强度的户外锻炼。"
        case ...200: return "中度污染，敏感人群避免长时间户外活动，一般人群适量减少户外运动，外出可佩戴口罩。"
        case ...300: return "重度污染，尽量留在室内并关闭门窗，减少户外运动，必要外出请做好防护。"
        default: return "严重污染，应停留在室内，避免户外活动，必要外出请佩戴防护口罩。"
        }
    }

    @ViewBuilder
    private var hourlyCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "24 小时趋势", systemImage: "chart.xyaxis.line")
            Picker("趋势指标", selection: $metric) {
                ForEach(AQIHourlyMetric.allCases) { item in
                    Text(item.title).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: metric) { _, _ in
                selectedIndex = 0
            }

            let points = series
            if points.isEmpty {
                Text("暂无逐小时\(metric.title)数据")
                    .font(.subheadline)
                    .foregroundStyle(CYTheme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 12)
            } else {
                let values = points.map { $0.value }
                let labels = stride(from: 0, to: points.count, by: 6).map { index in
                    ChartLabel(index: index, text: index == 0 ? "现在" : CYFormat.hourShort(points[index].datetime))
                }
                let tint: Color = metric == .aqi ? levelColor : Color.cyHex("8E8E93")
                if let index = selectedIndex, index >= 0, index < points.count {
                    HStack(spacing: 6) {
                        Text(CYFormat.hourDateTime(points[index].datetime))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                        Spacer(minLength: 4)
                        Text(formatValue(values[index]))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(metric == .aqi ? Color.cyHex(CYFormat.aqiColorHex(values[index])) : Color.primary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                InteractiveLineChart(
                    values: values,
                    labels: labels,
                    tint: tint,
                    valueFormatter: { formatValue($0) },
                    bubbleTitle: { index in
                        guard index >= 0, index < points.count else { return "" }
                        return CYFormat.hourShort(points[index].datetime)
                    },
                    selectedIndex: $selectedIndex
                )
                .frame(height: 240)

                if !values.isEmpty {
                    let avg = values.reduce(0, +) / Double(values.count)
                    HStack(spacing: 8) {
                        summaryCell("最高", values.max())
                        summaryCell("最低", values.min())
                        summaryCell("平均", avg)
                    }
                }
            }
        }
        .cyCard()
    }

    private func formatValue(_ value: Double) -> String {
        switch metric {
        case .aqi:
            return "\(Int(value.rounded())) \(CYFormat.aqiLevel(value))"
        case .pm25:
            return String(format: "%.0f μg/m³", value)
        }
    }

    private func summaryCell(_ title: String, _ value: Double?) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(CYTheme.secondaryText)
            Text(value.map { formatValue($0) } ?? "--")
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private var pollutantsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "污染物浓度", systemImage: "aqi.medium")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                pollutantCell("PM2.5", fullName: "细颗粒物", value: air?.pm25, unit: "μg/m³")
                pollutantCell("PM10", fullName: "可吸入颗粒物", value: air?.pm10, unit: "μg/m³")
                pollutantCell("O₃", fullName: "臭氧", value: air?.o3, unit: "μg/m³")
                pollutantCell("NO₂", fullName: "二氧化氮", value: air?.no2, unit: "μg/m³")
                pollutantCell("SO₂", fullName: "二氧化硫", value: air?.so2, unit: "μg/m³")
                pollutantCell("CO", fullName: "一氧化碳", value: air?.co, unit: "mg/m³")
            }
        }
        .cyCard()
    }

    private func pollutantCell(_ title: String, fullName: String, value: Double?, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Spacer(minLength: 2)
                Text(pollutantValue(value))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
            }
            Text("\(fullName) · \(unit)")
                .font(.caption2)
                .foregroundStyle(CYTheme.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .minimumScaleFactor(0.75)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title) \(pollutantValue(value)) \(unit)")
    }

    private func pollutantValue(_ value: Double?) -> String {
        guard let value else { return "--" }
        if value >= 10 { return String(Int(value.rounded())) }
        return String(format: "%.1f", value)
    }
}