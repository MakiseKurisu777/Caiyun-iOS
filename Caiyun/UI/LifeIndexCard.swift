import SwiftUI

struct LifeIndexCard: View {
    let daily: CYDaily?
    let realtime: CYRealtime?

    private struct LifeItem: Identifiable {
        let id: String
        let title: String
        let symbol: String
        let detail: String
    }

    private var items: [LifeItem] {
        var result: [LifeItem] = []
        let index = daily?.lifeIndex

        if let desc = index?.ultraviolet?.first?.desc ?? realtime?.lifeIndex?.ultraviolet?.desc, !desc.isEmpty {
            result.append(LifeItem(id: "uv", title: "紫外线", symbol: "sun.max.fill", detail: desc))
        }
        if let desc = index?.dressing?.first?.desc, !desc.isEmpty {
            result.append(LifeItem(id: "dressing", title: "穿衣", symbol: "tshirt.fill", detail: desc))
        }
        if let desc = index?.comfort?.first?.desc ?? realtime?.lifeIndex?.comfort?.desc, !desc.isEmpty {
            result.append(LifeItem(id: "comfort", title: "舒适度", symbol: "face.smiling", detail: desc))
        }
        if let desc = index?.coldRisk?.first?.desc, !desc.isEmpty {
            result.append(LifeItem(id: "cold", title: "感冒", symbol: "cross.case.fill", detail: desc))
        }
        if let desc = index?.carWashing?.first?.desc, !desc.isEmpty {
            result.append(LifeItem(id: "car", title: "洗车", symbol: "car.fill", detail: desc))
        }
        return result
    }

    var body: some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionTitle(title: "生活指数", systemImage: "figure.walk")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                    ForEach(items) { item in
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
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.85)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(10)
                        .background(CYTheme.tileBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("\(item.title) \(item.detail)")
                    }
                }
            }
            .cyCard()
        }
    }
}