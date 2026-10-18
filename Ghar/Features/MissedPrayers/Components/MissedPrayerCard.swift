import SwiftUI

struct MissedPrayerCard: View {
    let name: String
    let icon: String
    let remaining: Int
    let gradientColors: [Color]
    let onDecrement: () -> Void
    let onIncrement: () -> Void

    var body: some View {
        HStack(spacing: Theme.Spacing.sm) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [(gradientColors.first ?? Theme.Colors.primary).opacity(0.15), (gradientColors.first ?? Theme.Colors.primary).opacity(0.05)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 36, height: 36)

                Image(systemName: icon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(
                        LinearGradient(
                            colors: gradientColors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text(remaining > 0 ? "\(remaining) \(String(localized: "remaining", bundle: LanguageManager.bundle))" : String(localized: "All caught up!", bundle: LanguageManager.bundle))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(remaining > 0 ? Theme.Colors.textTertiary : Theme.Colors.success)
            }

            Spacer(minLength: 4)

            HStack(spacing: 8) {
                Button(action: onDecrement) {
                    ZStack {
                        Circle()
                            .fill(
                                remaining > 0
                                    ? LinearGradient(
                                        colors: [Theme.Colors.accentWarm, Theme.Colors.secondary],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                    : LinearGradient(
                                        colors: [Theme.Colors.surfaceSecondary, Theme.Colors.surfaceSecondary],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                            )
                            .frame(width: 30, height: 30)

                        Image(systemName: "minus")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(remaining > 0 ? .white : Theme.Colors.textTertiary)
                    }
                }
                .disabled(remaining <= 0)

                Text("\(remaining)")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(remaining > 0 ? Theme.Colors.accentWarm : Theme.Colors.success)
                    .contentTransition(.numericText(value: Double(remaining)))
                    .animation(.spring(response: 0.3, dampingFraction: 0.8), value: remaining)
                    .frame(minWidth: 32, alignment: .center)

                Button(action: onIncrement) {
                    ZStack {
                        Circle()
                            .fill(Theme.Colors.surfaceSecondary)
                            .frame(width: 30, height: 30)

                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Theme.Colors.textSecondary)
                    }
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 10)
        .glassCard(radius: Theme.Radius.lg, padding: 0)
    }
}
