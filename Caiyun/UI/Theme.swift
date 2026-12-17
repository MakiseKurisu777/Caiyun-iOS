import SwiftUI
import Foundation

enum CYTheme {
    static let accent = Color(red: 0.13, green: 0.44, blue: 0.93)
    static let cardBackground = Color(uiColor: .secondarySystemGroupedBackground)
    static let pageBackground = Color(uiColor: .systemGroupedBackground)
    static let secondaryText = Color(uiColor: .secondaryLabel)
    static let tertiaryText = Color(uiColor: .tertiaryLabel)
    static let tileBackground = Color.primary.opacity(0.045)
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

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(CYTheme.cardBackground, in: RoundedRectangle(cornerRadius: CYTheme.cardCorner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: CYTheme.cardCorner, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.05), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.04), radius: 12, x: 0, y: 4)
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