import SwiftUI

struct AlertsCard: View {
    let items: [CYAlertItem]
    @State private var expandedIDs: Set<String> = []

    var body: some View {
        VStack(spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                alertBubble(item)
            }
        }
    }

    private func alertBubble(_ item: CYAlertItem) -> some View {
        let expanded = expandedIDs.contains(item.id)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Text(item.displayTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Spacer(minLength: 4)
                if let level = item.displayLevel {
                    Text(level)
                        .font(.caption2.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.orange.opacity(0.18), in: Capsule())
                        .foregroundStyle(.orange)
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
                Text(item.displayLocation)
                    .lineLimit(1)
                if !item.displaySource.isEmpty {
                    Text("·")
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
                }
            }
            .font(.caption2)
            .foregroundStyle(CYTheme.tertiaryText)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.10), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.25), lineWidth: 1)
        )
    }
}