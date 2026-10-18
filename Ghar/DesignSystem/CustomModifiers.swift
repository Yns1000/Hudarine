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
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Color(UIColor.secondarySystemGroupedBackground))
            )
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .shadow(
                color: colorScheme == .light
                    ? .black.opacity(0.08)
                    : .black.opacity(0.25),
                radius: colorScheme == .light ? 10 : 8,
                x: 0,
                y: colorScheme == .light ? 4 : 2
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

struct PremiumCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(UIColor.secondarySystemGroupedBackground))
            )
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(
                color: colorScheme == .light
                    ? .black.opacity(0.08)
                    : .black.opacity(0.25),
                radius: colorScheme == .light ? 10 : 8,
                x: 0,
                y: colorScheme == .light ? 4 : 2
            )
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

    func premiumCard() -> some View {
        modifier(PremiumCardModifier())
    }
}
