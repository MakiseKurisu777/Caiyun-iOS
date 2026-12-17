import SwiftUI

struct LifeIndexHistoryItem: Identifiable {
    let id: String
    let label: String
    let detail: String
}

struct LifeIndexEntry: Identifiable {
    let id: String
    let title: String
    let symbol: String
    let detail: String
    let history: [LifeIndexHistoryItem]
}

struct LifeIndexCard: View {
    let daily: CYDaily?
    let realtime: CYRealtime?

    @State private var selectedEntry: LifeIndexEntry?

    private var items: [LifeIndexEntry] {
        var result: [LifeIndexEntry] = []
        let index = daily?.lifeIndex

        let uvItems = index?.ultraviolet ?? []
        let uvDaily = index?.ultraviolet?.first?.desc
        let uvRealtime = realtime?.lifeIndex?.ultraviolet?.desc
        if let desc = uvDaily ?? uvRealtime, !desc.isEmpty {
            result.append(LifeIndexEntry(id: "uv", title: "紫外线", symbol: "sun.max.fill", detail: desc, history: history(uvItems, fallback: desc)))
        }

        let dressingItems = index?.dressing ?? []
        if let desc = index?.dressing?.first?.desc, !desc.isEmpty {
            result.append(LifeIndexEntry(id: "dressing", title: "穿衣", symbol: "tshirt.fill", detail: desc, history: history(dressingItems, fallback: desc)))
        }

        let comfortItems = index?.comfort ?? []
        let comfortDaily = index?.comfort?.first?.desc
        let comfortRealtime = realtime?.lifeIndex?.comfort?.desc
        if let desc = comfortDaily ?? comfortRealtime, !desc.isEmpty {
            result.append(LifeIndexEntry(id: "comfort", title: "舒适度", symbol: "face.smiling", detail: desc, history: history(comfortItems, fallback: desc)))
        }

        let coldItems = index?.coldRisk ?? []
        if let desc = index?.coldRisk?.first?.desc, !desc.isEmpty {
            result.append(LifeIndexEntry(id: "cold", title: "感冒", symbol: "cross.case.fill", detail: desc, history: history(coldItems, fallback: desc)))
        }

        let carItems = index?.carWashing ?? []
        if let desc = index?.carWashing?.first?.desc, !desc.isEmpty {
            result.append(LifeIndexEntry(id: "car", title: "洗车", symbol: "car.fill", detail: desc, history: history(carItems, fallback: desc)))
        }
        return result
    }

    private func history(_ raw: [CYLifeIndexItem]?, fallback: String) -> [LifeIndexHistoryItem] {
        var seen = Set<String>()
        var result: [LifeIndexHistoryItem] = []
        for item in raw ?? [] {
            guard let desc = item.desc?.trimmingCharacters(in: .whitespacesAndNewlines), !desc.isEmpty else { continue }
            let key = String((item.date ?? "").prefix(10))
            let id = key.isEmpty ? desc : key
            guard seen.insert(id).inserted else { continue }
            let label = key.isEmpty ? "今日" : CYFormat.dayLabel(key)
            result.append(LifeIndexHistoryItem(id: id, label: label, detail: desc))
        }
        if result.isEmpty {
            result.append(LifeIndexHistoryItem(id: "current", label: "今日", detail: fallback))
        }
        return result
    }

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "生活指数", systemImage: "figure.walk")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                    ForEach(items) { item in
                        Button {
                            selectedEntry = item
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: item.symbol)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(CYTheme.accent)
                                    .frame(width: 34, height: 34)
                                    .background(CYTheme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title)
                                        .font(.caption)
                                        .foregroundStyle(CYTheme.secondaryText)
                                    Text(item.detail)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                        .lineLimit(2)
                                        .minimumScaleFactor(0.85)
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(CYTheme.tertiaryText)
                            }
                            .padding(10)
                            .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(CardPressStyle(scale: 0.98))
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("\(item.title) \(item.detail)")
                        .accessibilityHint("轻点查看详情")
                    }
                }
            }
            .cyCard()
            .sheet(item: $selectedEntry) { entry in
                LifeIndexDetailView(entry: entry)
                    .presentationDragIndicator(.visible)
            }
        }
    }
}

struct LifeIndexDetailView: View {
    let entry: LifeIndexEntry
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    VStack(spacing: 12) {
                        Image(systemName: entry.symbol)
                            .font(.system(size: 34, weight: .semibold))
                            .foregroundStyle(CYTheme.accent)
                            .frame(width: 72, height: 72)
                            .background(CYTheme.accent.opacity(0.12), in: Circle())
                        Text(entry.title)
                            .font(.title3.weight(.semibold))
                        Text(entry.detail)
                            .font(.headline.weight(.medium))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity)
                    .cyCard()

                    if entry.history.count > 1 {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionTitle(title: "未来几天", systemImage: "calendar")
                            ForEach(Array(entry.history.prefix(7).enumerated()), id: \.element.id) { index, item in
                                if index > 0 { Divider().opacity(0.5) }
                                HStack(alignment: .top, spacing: 12) {
                                    Text(item.label)
                                        .font(.subheadline.weight(.semibold))
                                        .frame(width: 48, alignment: .leading)
                                    Text(item.detail)
                                        .font(.subheadline)
                                        .foregroundStyle(CYTheme.secondaryText)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Spacer(minLength: 0)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                        .cyCard()
                    }

                    Text("生活指数来自彩云天气预报，仅供日常参考。")
                        .font(.caption2)
                        .foregroundStyle(CYTheme.tertiaryText)
                        .padding(.vertical, 4)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(CYTheme.pageBackground.ignoresSafeArea())
            .navigationTitle("\(entry.title)指数")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}