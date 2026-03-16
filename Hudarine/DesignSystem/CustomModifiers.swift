import SwiftUI

struct CardModifier: ViewModifier {
    var padding: CGFloat = Theme.Spacing.md

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Theme.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
            .shadow(
                color: Theme.Shadow.soft.color,
                radius: Theme.Shadow.soft.radius,
                x: Theme.Shadow.soft.x,
                y: Theme.Shadow.soft.y
            )
    }
}

struct GlassCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    var radius: CGFloat = Theme.Radius.md
    var padding: CGFloat = Theme.Spacing.md

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .fill(.ultraThinMaterial)

                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: colorScheme == .light
                                    ? [Color.black.opacity(0.10), Color.black.opacity(0.04), Color.black.opacity(0.06)]
                                    : [Theme.Colors.glassBorderBright, Theme.Colors.glassBorderFaint, Theme.Colors.glassBorderMid],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: colorScheme == .light ? 0.75 : 0.5
                        )
                }
                .shadow(
                    color: colorScheme == .light ? .black.opacity(0.06) : Theme.Shadow.soft.color,
                    radius: colorScheme == .light ? 14 : Theme.Shadow.soft.radius,
                    x: 0,
                    y: colorScheme == .light ? 6 : Theme.Shadow.soft.y
                )
            )
    }
}

struct SectionHeaderModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(Theme.Typography.headline)
            .foregroundStyle(Theme.Colors.textPrimary)
    }
}

extension View {
    func cardStyle(padding: CGFloat = Theme.Spacing.md) -> some View {
        modifier(CardModifier(padding: padding))
    }

    func glassCard(radius: CGFloat = Theme.Radius.md, padding: CGFloat = Theme.Spacing.md) -> some View {
        modifier(GlassCardModifier(radius: radius, padding: padding))
    }

    func sectionHeader() -> some View {
        modifier(SectionHeaderModifier())
    }
}
