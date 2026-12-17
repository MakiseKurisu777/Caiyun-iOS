import SwiftUI
import UIKit
import Foundation

enum CYTheme {
    /// 跟随系统深浅色自动调亮的强调色，避免深色模式对比度偏低。
    static let accent = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.28, green: 0.60, blue: 1.0, alpha: 1)
            : UIColor(red: 0.10, green: 0.42, blue: 0.94, alpha: 1)
    })
    static let cardBackground = Color(uiColor: .secondarySystemGroupedBackground)
    static let pageBackground = Color(uiColor: .systemGroupedBackground)
    static let secondaryText = Color(uiColor: .secondaryLabel)
    static let tertiaryText = Color(uiColor: .tertiaryLabel)
    static let tileBackground = Color(uiColor: .tertiarySystemFill)
    static let cardCorner: CGFloat = 24
}

extension Color {
    static func cyHex(_ hex: String) -> Color {
        var text = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("#") { text.removeFirst() }
        var value: UInt64 = 0
        Scanner(string: text).scanHexInt64(&value)
        let red = Double((value & 0xFF0000) >> 16) / 255.0
        let green = Double((value & 0x00FF00) >> 8) / 255.0
        let blue = Double(value & 0x0000FF) / 255.0
        return Color(red: red, green: green, blue: blue)
    }
}

struct CardSurface: ViewModifier {
    var padding: CGFloat = 16
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(CYTheme.cardBackground, in: RoundedRectangle(cornerRadius: CYTheme.cardCorner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: CYTheme.cardCorner, style: .continuous)
                    .strokeBorder(Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.04), lineWidth: 1)
            )
            .shadow(
                color: Color.black.opacity(colorScheme == .dark ? 0 : 0.04),
                radius: 12,
                x: 0,
                y: 4
            )
    }
}

extension View {
    func cyCard(padding: CGFloat = 16) -> some View {
        modifier(CardSurface(padding: padding))
    }
}

struct SectionTitle: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.footnote.weight(.semibold))
            Text(title)
                .font(.footnote.weight(.semibold))
        }
        .foregroundStyle(CYTheme.secondaryText)
        .accessibilityAddTraits(.isHeader)
    }
}

/// 卡片右上角的统一文字操作按钮，保证点击热区足够大。
struct CardHeaderButton: View {
    let title: String
    var symbol: String = "chevron.right"
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 3) {
                Text(title)
                Image(systemName: symbol)
                    .font(.caption2.weight(.semibold))
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(CYTheme.accent)
            .padding(.vertical, 8)
            .padding(.horizontal, 4)
            .frame(minHeight: 36)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// 卡片内可点控件的轻量按压反馈。
struct CardPressStyle: ButtonStyle {
    var scale: CGFloat = 0.98

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}