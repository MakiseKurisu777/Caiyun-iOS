import SwiftUI

struct AlertsCard: View {
    let items: [CYAlertItem]
    @State private var expandedIDs: Set<String> = []

    var body: some View {
        VStack(spacing: 10) {
            ForEach(items) { item in
                alertBubble(item)
            }
        }
    }

    private func tintColor(_ item: CYAlertItem) -> Color {
        if let hex = item.tintHex, !hex.isEmpty {
            return Color.cyHex(hex)
        }
        return .orange
    }

    private func alertBubble(_ item: CYAlertItem) -> some View {
        let expanded = expandedIDs.contains(item.id)
        let tint = tintColor(item)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(tint)
                Text(item.displayTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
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
                    .lineLimit(expanded ? nil : 2)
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
                if !item.displayDescription.isEmpty {
                    Button(expanded ? "收起" : "详情") {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            if expanded {
                                expandedIDs.remove(item.id)
                            } else {
                                expandedIDs.insert(item.id)
                            }
                        }
                    }
                    .font(.caption.weight(.semibold))
                    .padding(.vertical, 4)
                    .padding(.horizontal, 2)
                    .contentShape(Rectangle())
                }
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
    }
}