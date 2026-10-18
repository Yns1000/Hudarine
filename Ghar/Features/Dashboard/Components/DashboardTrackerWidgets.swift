import SwiftUI

struct QadaTrackerRow: View {
    let qadaVM: MissedPrayersViewModel

    var body: some View {
        NavigationLink(value: DashboardViewModel.Destination.missedPrayers) {
            if qadaVM.hasData {
                filledRow
            } else {
                emptyRow
            }
        }
        .buttonStyle(.plain)
    }

    private var filledRow: some View {
        HStack(spacing: Theme.Spacing.md) {
            ZStack {
                Circle()
                    .stroke(Theme.Colors.surfaceSecondary.opacity(0.5), lineWidth: 4)
                    .frame(width: 40, height: 40)

                Circle()
                    .trim(from: 0, to: min(max(qadaVM.globalProgress, 0), 1))
                    .stroke(
                        LinearGradient(
                            colors: [Theme.Colors.accentWarm, Theme.Colors.secondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 4, lineCap: .round)
                    )
                    .frame(width: 40, height: 40)
                    .rotationEffect(.degrees(-90))

                Text("\(Int(min(max(qadaVM.globalProgress, 0), 1) * 100))")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Qada Tracker", bundle: LanguageManager.bundle)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("\(qadaVM.data.totalRemaining) \(qadaVM.data.totalRemaining == 1 ? String(localized: "prayer remaining", bundle: LanguageManager.bundle) : String(localized: "prayers remaining", bundle: LanguageManager.bundle))")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }

            Spacer()

            HStack(spacing: 10) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(qadaVM.isAutoAccumulationActive ? Theme.Colors.success : Theme.Colors.textTertiary.opacity(0.3))
                        .frame(width: 6, height: 6)
                    Text(qadaVM.isAutoAccumulationActive
                        ? String(localized: "Auto", bundle: LanguageManager.bundle)
                        : String(localized: "Manual", bundle: LanguageManager.bundle))
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(qadaVM.isAutoAccumulationActive ? Theme.Colors.success : Theme.Colors.textTertiary)
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 12)
        .glassCard(radius: Theme.Radius.lg, padding: 0)
    }

    private var emptyRow: some View {
        TrackerEmptyRow(
            icon: "clock.arrow.circlepath",
            iconColor: Theme.Colors.accentWarm,
            title: String(localized: "Qada Tracker", bundle: LanguageManager.bundle),
            subtitle: String(localized: "Track and catch up missed prayers", bundle: LanguageManager.bundle)
        )
    }
}

struct FastingTrackerRow: View {
    let fastingVM: FastingViewModel

    var body: some View {
        NavigationLink(value: DashboardViewModel.Destination.fastingTracker) {
            if fastingVM.hasData || fastingVM.isRamadan {
                filledRow
            } else {
                emptyRow
            }
        }
        .buttonStyle(.plain)
    }

    private var filledRow: some View {
        HStack(spacing: Theme.Spacing.md) {
            ZStack {
                Circle()
                    .stroke(Theme.Colors.surfaceSecondary.opacity(0.5), lineWidth: 4)
                    .frame(width: 40, height: 40)

                Circle()
                    .trim(from: 0, to: min(max(fastingVM.progress, 0), 1))
                    .stroke(
                        LinearGradient(
                            colors: [Theme.Colors.secondary, Theme.Colors.accentWarm],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 4, lineCap: .round)
                    )
                    .frame(width: 40, height: 40)
                    .rotationEffect(.degrees(-90))

                Image(systemName: fastingVM.isRamadan ? "moon.stars.fill" : "moon.stars")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.Colors.secondary)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(fastingVM.isRamadan
                    ? String(localized: "Ramadan", bundle: LanguageManager.bundle)
                    : String(localized: "Fasting Tracker", bundle: LanguageManager.bundle))
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text(fastingVM.daysRemaining > 0
                     ? "\(fastingVM.daysRemaining) \(String(localized: "days to catch up", bundle: LanguageManager.bundle))"
                     : (fastingVM.isRamadan ? "\(String(localized: "Day", bundle: LanguageManager.bundle)) \(fastingVM.ramadanDayNumber ?? 1) \(String(localized: "of", bundle: LanguageManager.bundle)) 30" : String(localized: "All caught up!", bundle: LanguageManager.bundle)))
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(fastingVM.daysRemaining > 0 ? Theme.Colors.textTertiary : Theme.Colors.success)
            }

            Spacer()

            if fastingVM.isRamadan {
                actionButton(
                    title: String(localized: "Missed", bundle: LanguageManager.bundle),
                    colors: [Theme.Colors.accentWarm, Theme.Colors.accentWarm.opacity(0.8)]
                ) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        fastingVM.addMissedDay()
                    }
                }
            } else if fastingVM.daysRemaining > 0 {
                actionButton(
                    title: String(localized: "Caught up", bundle: LanguageManager.bundle),
                    colors: [Theme.Colors.secondary, Theme.Colors.success]
                ) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        fastingVM.catchUpDay()
                    }
                }
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(Theme.Colors.textTertiary)
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 12)
        .glassCard(radius: Theme.Radius.lg, padding: 0)
    }

    private var emptyRow: some View {
        TrackerEmptyRow(
            icon: "moon.stars",
            iconColor: Theme.Colors.secondary,
            title: String(localized: "Fasting Tracker", bundle: LanguageManager.bundle),
            subtitle: String(localized: "Log fasts to make up before Ramadan", bundle: LanguageManager.bundle)
        )
    }

    private func actionButton(title: String, colors: [Color], action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(
                            LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
                        )
                )
        }
        .buttonStyle(.plain)
    }
}

private struct TrackerEmptyRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: Theme.Spacing.md) {
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.1))
                    .frame(width: 40, height: 40)

                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(iconColor)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text(subtitle)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }

            Spacer()

            Text("Set up", bundle: LanguageManager.bundle)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(iconColor)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(iconColor.opacity(0.12))
                .clipShape(Capsule())
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 12)
        .glassCard(radius: Theme.Radius.lg, padding: 0)
    }
}
