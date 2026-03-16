import SwiftUI

struct FeatureCard: View {
    let title: String
    let subtitle: String
    let icon: String
    var isSystemIcon: Bool = true
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [color.opacity(0.15), color.opacity(0.05)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 48, height: 48)

                if isSystemIcon {
                    Image(systemName: icon)
                        .font(.system(size: 22, weight: .medium))
                        .foregroundStyle(color)
                } else {
                    Image(icon)
                        .renderingMode(.template)
                        .resizable()
                        .interpolation(.high)
                        .antialiased(true)
                        .scaledToFit()
                        .frame(width: 26, height: 26)
                        .rotationEffect(.degrees(icon == "charity" ? 180 : 0))
                        .foregroundStyle(color)
                }
            }
            .padding(.bottom, Theme.Spacing.xs)

            Spacer(minLength: Theme.Spacing.xs)

            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text(title)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text(subtitle)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(height: 32, alignment: .topLeading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(Theme.Spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 160)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                    .fill(.ultraThinMaterial)

                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Theme.Colors.glassBorderBright,
                                Theme.Colors.glassBorderFaint,
                                Theme.Colors.glassBorderMid,
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.5
                    )
            }
            .shadow(
                color: Theme.Shadow.soft.color,
                radius: Theme.Shadow.soft.radius,
                x: Theme.Shadow.soft.x,
                y: Theme.Shadow.soft.y
            )
        )
    }
}

#Preview {
    FeatureCard(
        title: "Prayer Times",
        subtitle: "Next prayer in 2h 15m",
        icon: "clock.fill",
        color: Theme.Colors.primary
    )
    .frame(width: 170, height: 160)
    .padding()
}
