import SwiftUI

struct AlertsCard: View {
    let items: [CYAlertItem]
    @State private var selectedAlert: CYAlertItem?

    var body: some View {
        VStack(spacing: 10) {
            ForEach(items) { item in
                alertBubble(item)
            }
        }
        .sheet(item: $selectedAlert) { item in
            AlertDetailView(item: item)
                .presentationDragIndicator(.visible)
        }
    }

    private func tintColor(_ item: CYAlertItem) -> Color {
        if let hex = item.tintHex, !hex.isEmpty {
            return Color.cyHex(hex)
        }
        return .orange
    }

    private func alertBubble(_ item: CYAlertItem) -> some View {
        let tint = tintColor(item)
        return Button {
            selectedAlert = item
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(tint)
                    Text(item.displayTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    if let level = item.displayLevel {
                        Text(level)
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(tint.opacity(0.20), in: Capsule())
                            .foregroundStyle(.primary)
                    }
                }

                if !item.displayDescription.isEmpty {
                    Text(item.displayDescription)
                        .font(.footnote)
                        .foregroundStyle(CYTheme.secondaryText)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }

                HStack(spacing: 6) {
                    if !item.displayLocation.isEmpty {
                        Text(item.displayLocation)
                            .lineLimit(1)
                    }
                    if !item.displayLocation.isEmpty && !item.displaySource.isEmpty {
                        Text("·")
                    }
                    if !item.displaySource.isEmpty {
                        Text(item.displaySource)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    HStack(spacing: 2) {
                        Text("查看详情")
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .semibold))
                    }
                    .foregroundStyle(tint)
                }
                .font(.caption2)
                .foregroundStyle(CYTheme.tertiaryText)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(tint.opacity(0.28), lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(CardPressStyle(scale: 0.99))
        .accessibilityElement(children: .combine)
        .accessibilityHint("轻点查看预警全文")
    }
}

struct AlertDetailView: View {
    let item: CYAlertItem
    @Environment(\.dismiss) private var dismiss

    private var tint: Color {
        if let hex = item.tintHex, !hex.isEmpty {
            return Color.cyHex(hex)
        }
        return .orange
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(tint)
                            if let level = item.displayLevel {
                                Text(level)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(tint.opacity(0.20), in: Capsule())
                            }
                            Spacer(minLength: 0)
                        }
                        Text(item.displayTitle)
                            .font(.title3.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                        if !item.displayLocation.isEmpty || !item.displaySource.isEmpty {
                            Text([item.displayLocation, item.displaySource].filter { !$0.isEmpty }.joined(separator: " · "))
                                .font(.caption)
                                .foregroundStyle(CYTheme.secondaryText)
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(tint.opacity(0.25), lineWidth: 1)
                    )

                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle(title: "预警内容", systemImage: "doc.text")
                        Text(item.displayDescription.isEmpty ? "暂无详细描述" : item.displayDescription)
                            .font(.body)
                            .lineSpacing(4)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .cyCard()

                    Text("预警信息由气象部门发布，请以官方最新通报为准。")
                        .font(.caption2)
                        .foregroundStyle(CYTheme.tertiaryText)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(CYTheme.pageBackground.ignoresSafeArea())
            .navigationTitle("气象预警")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}