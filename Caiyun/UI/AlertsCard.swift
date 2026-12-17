import SwiftUI
import Combine

struct AlertsCard: View {
    let items: [CYAlertItem]
    @State private var selectedAlert: CYAlertItem?
    @State private var page = 0
    @State private var isDragging = false
    @State private var lastInteraction = Date.distantPast
    private let ticker = Timer.publish(every: 5, on: .main, in: .common).autoconnect()

    /// 多条预警时一次只展示一条并自动轮播；用户手动翻页后暂停一段时间。
    var body: some View {
        VStack(spacing: 2) {
            TabView(selection: $page) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    alertBubble(item)
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 96)
            .simultaneousGesture(
                DragGesture(minimumDistance: 8)
                    .onChanged { _ in
                        isDragging = true
                    }
                    .onEnded { _ in
                        isDragging = false
                        lastInteraction = Date()
                    }
            )

            if items.count > 1 {
                pageIndicator
            }
        }
        .onReceive(ticker) { _ in
            guard items.count > 1, selectedAlert == nil, !isDragging,
                  Date().timeIntervalSince(lastInteraction) > 20 else { return }
            withAnimation(.easeInOut(duration: 0.35)) {
                page = (page + 1) % items.count
            }
        }
        .onChange(of: items.count) { _, count in
            if page >= count { page = 0 }
        }
        .sheet(item: $selectedAlert) { item in
            AlertDetailView(item: item)
                .presentationDragIndicator(.visible)
        }
    }

    private var pageIndicator: some View {
        HStack(spacing: 2) {
            ForEach(0..<items.count, id: \.self) { index in
                Button {
                    lastInteraction = Date()
                    withAnimation(.easeInOut(duration: 0.3)) {
                        page = index
                    }
                } label: {
                    Capsule()
                        .fill(index == page ? tintColor(items[index]) : Color.primary.opacity(0.18))
                        .frame(width: index == page ? 16 : 6, height: 5)
                        .padding(.vertical, 3)
                        .padding(.horizontal, 6)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("第 \(index + 1) 条预警，共 \(items.count) 条")
            }
        }
        .frame(maxWidth: .infinity)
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
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(tint)
                    Text(item.displayTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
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

                Text(item.displayDescription)
                    .font(.footnote)
                    .foregroundStyle(CYTheme.secondaryText)
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 6) {
                    let source = [item.displayLocation, item.displaySource]
                        .filter { !$0.isEmpty }
                        .joined(separator: " · ")
                    if !source.isEmpty {
                        Text(source)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(tint)
                }
                .font(.caption2)
                .foregroundStyle(CYTheme.tertiaryText)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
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