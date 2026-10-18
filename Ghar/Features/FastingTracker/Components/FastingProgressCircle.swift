import SwiftUI

struct FastingProgressCircle: View {
    let progress: Double
    let daysRemaining: Int
    let totalMissed: Int
    let totalMadeUp: Int

    private var displayProgress: Double {
        min(max(progress, 0), 1)
    }

    var body: some View {
        VStack(spacing: Theme.Spacing.md) {
            ZStack {
                Circle()
                    .stroke(Theme.Colors.surfaceSecondary, lineWidth: 10)

                Circle()
                    .trim(from: 0, to: displayProgress)
                    .stroke(
                        LinearGradient(
                            colors: [Theme.Colors.secondary, Theme.Colors.accentWarm],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.8, dampingFraction: 0.7), value: displayProgress)

                VStack(spacing: 4) {
                    Text("\(daysRemaining)")
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textPrimary)
                        .contentTransition(.numericText(value: Double(daysRemaining)))
                        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: daysRemaining)

                    Text(daysRemaining == 1 ? String(localized: "day left", bundle: LanguageManager.bundle) : String(localized: "days left", bundle: LanguageManager.bundle))
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }
            .frame(width: 140, height: 140)

            if daysRemaining == 0 && totalMissed > 0 {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.Colors.success)
                    Text("Ready for Ramadan", bundle: LanguageManager.bundle)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.success)
                }
                .transition(.opacity.combined(with: .scale(scale: 0.9)))
            }

            HStack(spacing: 0) {
                statItem(value: totalMadeUp, label: String(localized: "Caught up", bundle: LanguageManager.bundle), color: Theme.Colors.success)
                    .frame(maxWidth: .infinity)

                Rectangle()
                    .fill(Theme.Colors.divider)
                    .frame(width: 0.5, height: 28)

                statItem(value: totalMissed, label: String(localized: "Total missed", bundle: LanguageManager.bundle), color: Theme.Colors.accentWarm)
                    .frame(maxWidth: .infinity)

                Rectangle()
                    .fill(Theme.Colors.divider)
                    .frame(width: 0.5, height: 28)

                statItem(value: Int(displayProgress * 100), label: String(localized: "Progress", bundle: LanguageManager.bundle), color: Theme.Colors.secondary, suffix: "%")
                    .frame(maxWidth: .infinity)
            }
            .padding(Theme.Spacing.md)
            .glassCard(radius: Theme.Radius.lg, padding: 0)
        }
    }

    private func statItem(value: Int, label: String, color: Color, suffix: String = "") -> some View {
        VStack(spacing: 2) {
            Text("\(value)\(suffix)")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .contentTransition(.numericText(value: Double(value)))
                .animation(.spring(response: 0.3, dampingFraction: 0.8), value: value)

            Text(label)
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.Colors.textTertiary)
        }
    }
}
