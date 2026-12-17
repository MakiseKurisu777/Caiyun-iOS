import SwiftUI

struct MinutelyCard: View {
    let minutely: CYMinutely?
    let keypoint: String?
    var cityName: String? = nil

    @EnvironmentObject private var settings: AppSettings
    @State private var showDetail = false
    @State private var selectedMinute: Int? = 0

    private var series: [Double] {
        Array((minutely?.precipitation2H ?? []).prefix(120))
    }

    private var hasRain: Bool {
        series.contains { $0 > 0.001 }
    }

    /// 接口在无降水时可能把 AQI 建议同时填进 forecast_keypoint 与 minutely.description，
    /// 这里剔除与顶部关键句重复的内容，避免同一句话在首屏出现两次。
    private var summaryText: String? {
        let keypoint = keypoint?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let desc = minutely?.description?.trimmingCharacters(in: .whitespacesAndNewlines), !desc.isEmpty else {
            return nil
        }
        if desc == keypoint { return nil }
        return desc
    }

    private func probabilityLabel(_ index: Int) -> String {
        switch index {
        case 0: return "30 分钟内"
        case 1: return "1 小时内"
        case 2: return "1.5 小时内"
        default: return "2 小时内"
        }
    }

    private var chartLabels: [ChartLabel] {
        minutelyLabels(count: series.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionTitle(title: "未来 2 小时降水", systemImage: "cloud.rain")
                Spacer()
                CardHeaderButton(title: "详情") {
                    showDetail = true
                }
                .accessibilityLabel("查看分钟级降水详情")
            }

            if let summaryText {
                Text(summaryText)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
            }

            if hasRain && series.count > 1 {
                HStack {
                    if let index = selectedMinute, index >= 0, index < series.count {
                        Text(index == 0 ? "现在" : "\(index) 分钟后")
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                        Spacer()
                        Text(settings.precipitationIntensity(series[index]))
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(CYTheme.accent)
                    } else {
                        Text("按住曲线左右滑动")
                            .font(.caption2)
                            .foregroundStyle(CYTheme.tertiaryText)
                    }
                }
                InteractiveLineChart(
                    values: series,
                    labels: chartLabels,
                    tint: CYTheme.accent,
                    valueFormatter: { settings.precipitationIntensity($0) },
                    showsBubble: true,
                    leadingInset: 46,
                    bubbleTitle: { index in index == 0 ? "现在" : "\(index) 分钟后" },
                    selectedIndex: $selectedMinute
                )
                .frame(height: 190)
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text("未来两小时无降水")
                        .font(.subheadline)
                        .foregroundStyle(CYTheme.secondaryText)
                }
                .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                .padding(.horizontal, 12)
                .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            if let probabilities = minutely?.probability, !probabilities.isEmpty {
                HStack(spacing: 8) {
                    ForEach(Array(probabilities.prefix(4).enumerated()), id: \.offset) { index, probability in
                        VStack(spacing: 2) {
                            Text(CYFormat.percent(probability))
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                            Text(probabilityLabel(index))
                                .font(.caption2)
                                .foregroundStyle(CYTheme.secondaryText)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
            }
        }
        .cyCard()
        .sheet(isPresented: $showDetail) {
            MinutelyDetailView(minutely: minutely, keypoint: keypoint, cityName: cityName)
                .environmentObject(settings)
                .presentationDragIndicator(.visible)
        }
    }
}

func minutelyLabels(count: Int) -> [ChartLabel] {
    guard count > 1 else { return [] }
    let last = count - 1
    var candidates = [0, 30, 60, 90, last].filter { $0 >= 0 && $0 < count }
    var seen = Set<Int>()
    candidates = candidates.filter { seen.insert($0).inserted }
    return candidates.map { index in
        let text: String
        if index == 0 {
            text = "现在"
        } else if index == last {
            text = "2小时"
        } else {
            text = "\(index)分"
        }
        return ChartLabel(index: index, text: text)
    }
}

struct MinutelyDetailView: View {
    let minutely: CYMinutely?
    let keypoint: String?
    let cityName: String?

    @EnvironmentObject private var settings: AppSettings
    @Environment(\.dismiss) private var dismiss
    @State private var selectedMinute: Int? = 0

    private var series: [Double] {
        Array((minutely?.precipitation2H ?? []).prefix(120))
    }

    private var hasRain: Bool {
        series.contains { $0 > 0.001 }
    }

    private var peakIndex: Int? {
        guard let maxValue = series.max(), maxValue > 0 else { return nil }
        return series.firstIndex(of: maxValue)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if series.isEmpty {
                        ContentUnavailableView("暂无分钟级降水数据", systemImage: "cloud.rain")
                            .padding(.top, 60)
                    } else if hasRain {
                        summaryCard
                        chartCard
                        probabilityCard
                    } else {
                        summaryCard
                        noRainCard
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(CYTheme.pageBackground.ignoresSafeArea())
            .navigationTitle(cityName.map { "\($0) · 分钟级降水" } ?? "分钟级降水")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "cloud.rain.fill")
                    .foregroundStyle(CYTheme.accent)
                Text("未来 2 小时降水")
                    .font(.headline)
                Spacer(minLength: 0)
                if let peakIndex {
                    Text("峰值 \(settings.precipitationIntensity(series[peakIndex]))")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(CYTheme.accent)
                        .monospacedDigit()
                }
            }
            if let desc = minutely?.description?.trimmingCharacters(in: .whitespacesAndNewlines), !desc.isEmpty, desc != keypoint {
                Text(desc)
                    .font(.subheadline.weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let peakIndex {
                Text("预计在约 \(peakIndex) 分钟后达到峰值 \(settings.precipitationIntensity(series[peakIndex]))。")
                    .font(.footnote)
                    .foregroundStyle(CYTheme.secondaryText)
            } else {
                Text("未来两小时无降水。")
                    .font(.footnote)
                    .foregroundStyle(CYTheme.secondaryText)
            }
        }
        .cyCard()
    }

    private var noRainCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.title2)
                .foregroundStyle(.green)
            VStack(alignment: .leading, spacing: 2) {
                Text("未来两小时无降水")
                    .font(.headline)
                Text("可以放心安排出行，无需携带雨具。")
                    .font(.caption)
                    .foregroundStyle(CYTheme.secondaryText)
            }
            Spacer(minLength: 0)
        }
        .cyCard()
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "分钟级降水强度", systemImage: "chart.xyaxis.line")
            if let index = selectedMinute, index >= 0, index < series.count {
                HStack(spacing: 6) {
                    Text(index == 0 ? "现在" : "\(index) 分钟后")
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                    Spacer(minLength: 4)
                    Text(settings.precipitationIntensity(series[index]))
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(CYTheme.accent)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            InteractiveLineChart(
                values: series,
                labels: minutelyLabels(count: series.count),
                tint: CYTheme.accent,
                valueFormatter: { settings.precipitationIntensity($0) },
                bubbleTitle: { index in index == 0 ? "现在" : "\(index) 分钟后" },
                selectedIndex: $selectedMinute
            )
            .frame(height: 260)
            Text("按住曲线左右滑动查看任意分钟的降水强度；降水强度单位 \(settings.precipitationUnit.shortTitle)/h。")
                .font(.caption2)
                .foregroundStyle(CYTheme.tertiaryText)
        }
        .cyCard()
    }

    @ViewBuilder
    private var probabilityCard: some View {
        if let probabilities = minutely?.probability, !probabilities.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "降水概率", systemImage: "drop.fill")
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(Array(probabilities.prefix(4).enumerated()), id: \.offset) { index, probability in
                        SmallInfoCell(title: probabilityTitle(index), value: CYFormat.percent(probability))
                    }
                }
            }
            .cyCard()
        }
    }

    private func probabilityTitle(_ index: Int) -> String {
        switch index {
        case 0: return "30 分钟内"
        case 1: return "1 小时内"
        case 2: return "1.5 小时内"
        default: return "2 小时内"
        }
    }
}