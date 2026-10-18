import SwiftUI

struct QadaProgressHeader: View {
    let progress: Double
    let totalRemaining: Int
    let totalCompleted: Int

    private var displayProgress: Double {
        min(max(progress, 0), 1)
    }

    private var daysRemaining: Int {
        let maxPerPrayer = totalRemaining > 0 ? totalRemaining : 0
        return (maxPerPrayer + 4) / 5
    }

    private var totalPrayers: Int {
        totalCompleted + totalRemaining
    }

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            ZStack {
                Circle()
                    .stroke(Theme.Colors.surfaceSecondary, lineWidth: 7)

                Circle()
                    .trim(from: 0, to: displayProgress)
                    .stroke(
                        LinearGradient(
                            colors: [Theme.Colors.accentWarm, Theme.Colors.secondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 7, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.8, dampingFraction: 0.7), value: displayProgress)

                Text("\(Int(displayProgress * 100))%")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .contentTransition(.numericText(value: displayProgress))
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: displayProgress)
            }
            .frame(width: 80, height: 80)

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 0) {
                    statItem(
                        value: totalCompleted,
                        label: String(localized: "Prayed", bundle: LanguageManager.bundle),
                        color: Theme.Colors.success
                    )
                    .frame(maxWidth: .infinity)

                    Rectangle()
                        .fill(Theme.Colors.divider)
                        .frame(width: 0.5, height: 28)

                    statItem(
                        value: totalRemaining,
                        label: String(localized: "Remaining", bundle: LanguageManager.bundle),
                        color: Theme.Colors.accentWarm
                    )
                    .frame(maxWidth: .infinity)

                    Rectangle()
                        .fill(Theme.Colors.divider)
                        .frame(width: 0.5, height: 28)

                    statItem(
                        value: daysRemaining,
                        label: String(localized: daysRemaining == 1 ? "Day" : "Days", bundle: LanguageManager.bundle),
                        color: Theme.Colors.primary
                    )
                    .frame(maxWidth: .infinity)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Theme.Colors.surfaceSecondary)
                            .frame(height: 5)

                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Theme.Colors.accentWarm, Theme.Colors.secondary],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geo.size.width * displayProgress, height: 5)
                            .animation(.spring(response: 0.8, dampingFraction: 0.7), value: displayProgress)
                    }
                }
                .frame(height: 5)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(Theme.Spacing.md)
        .frame(maxWidth: .infinity)
        .glassCard(radius: Theme.Radius.xl, padding: 0)
    }

    private func statItem(value: Int, label: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text("\(value)")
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
