import SwiftUI

struct KhatamProgressCard: View {
    let khatamVM: KhatamViewModel
    var onStartKhatam: (() -> Void)?
    var onEditKhatam: (() -> Void)?

    var body: some View {
        Group {
            if let plan = khatamVM.activePlan {
                if plan.isCompleted {
                    completedCard(plan)
                } else {
                    activeCard(plan)
                }
            } else {
                startCard
            }
        }
    }

    private func activeCard(_ plan: KhatamPlan) -> some View {
        VStack(spacing: Theme.Spacing.md) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "book.closed.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Theme.Colors.primary)
                    Text("Khatam Journey", bundle: LanguageManager.bundle)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.primary)
                }

                Spacer()

                Button {
                    onEditKhatam?()
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .frame(width: 30, height: 30)
                        .background(Theme.Colors.surfaceSecondary)
                        .clipShape(Circle())
                }
            }

            HStack(spacing: Theme.Spacing.lg) {
                progressRing(progress: plan.progress, percent: plan.percentComplete)

                VStack(alignment: .leading, spacing: 6) {
                    Text("\(plan.ayahsRead) / \(KhatamPlan.totalAyahs)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Text("ayahs read", bundle: LanguageManager.bundle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.Colors.textTertiary)

                    HStack(spacing: Theme.Spacing.sm) {
                        statPill(icon: "target", value: "\(plan.dailyTarget)/day")
                        statPill(icon: "calendar", value: "\(plan.daysRemaining)d left")
                    }
                }

                Spacer()
            }

            encouragementText(for: plan)
        }
        .padding(Theme.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Theme.Colors.primary.opacity(0.3), Theme.Colors.primary.opacity(0.05)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
    }

    private func completedCard(_ plan: KhatamPlan) -> some View {
        VStack(spacing: Theme.Spacing.md) {
            HStack(spacing: 6) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.Colors.secondary)
                Text("Khatam Complete!", bundle: LanguageManager.bundle)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.secondary)

                Spacer()
            }

            Text("Masha'Allah, you have completed the entire Quran.", bundle: LanguageManager.bundle)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Theme.Colors.textSecondary)
                .multilineTextAlignment(.center)

            HStack(spacing: Theme.Spacing.md) {
                Button {
                    khatamVM.deletePlan()
                } label: {
                    Text("Dismiss", bundle: LanguageManager.bundle)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Theme.Colors.surfaceSecondary)
                        .clipShape(Capsule())
                }

                Button {
                    onStartKhatam?()
                } label: {
                    Text("Start New", bundle: LanguageManager.bundle)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Theme.Colors.primary)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(Theme.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Theme.Colors.secondary.opacity(0.4), Theme.Colors.secondary.opacity(0.1)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
    }

    private var startCard: some View {
        VStack(spacing: Theme.Spacing.md) {
            HStack(spacing: 6) {
                Image(systemName: "book.closed.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.Colors.primary)
                Text("Khatam Planner", bundle: LanguageManager.bundle)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.primary)

                Spacer()
            }

            VStack(spacing: 6) {
                Text("Start a Khatam Journey", bundle: LanguageManager.bundle)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("Set a goal to complete the Quran and track your daily progress.", bundle: LanguageManager.bundle)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                onStartKhatam?()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 12, weight: .bold))
                    Text("Begin Khatam", bundle: LanguageManager.bundle)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous)
                        .fill(Theme.Colors.primary)
                )
                .shadow(color: Theme.Colors.primary.opacity(0.3), radius: 8, x: 0, y: 4)
            }
        }
        .padding(Theme.Spacing.md)
        .premiumCard()
    }

    private func progressRing(progress: Double, percent: Int) -> some View {
        ZStack {
            Circle()
                .stroke(Theme.Colors.primary.opacity(0.1), lineWidth: 8)

            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    AngularGradient(
                        colors: [Theme.Colors.primary, Theme.Colors.primaryLight, Theme.Colors.primary],
                        center: .center
                    ),
                    style: StrokeStyle(lineWidth: 8, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.6), value: progress)

            VStack(spacing: 0) {
                Text("\(percent)")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)
                Text("%")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
        }
        .frame(width: 72, height: 72)
    }

    private func statPill(icon: String, value: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .bold))
            Text(value)
                .font(.system(size: 10, weight: .bold, design: .rounded))
        }
        .foregroundStyle(Theme.Colors.textTertiary)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Theme.Colors.surfaceSecondary)
        .clipShape(Capsule())
    }

    private func encouragementText(for plan: KhatamPlan) -> some View {
        let message: String = {
            switch plan.progress {
            case 0..<0.1:
                return String(localized: "Every journey begins with a single ayah. You got this!", bundle: LanguageManager.bundle)
            case 0.1..<0.25:
                return String(localized: "Great start! Keep the momentum going.", bundle: LanguageManager.bundle)
            case 0.25..<0.5:
                return String(localized: "A quarter done, you're building a beautiful habit.", bundle: LanguageManager.bundle)
            case 0.5..<0.75:
                return String(localized: "Halfway there! Masha'Allah, keep it up.", bundle: LanguageManager.bundle)
            case 0.75..<0.95:
                return String(localized: "Almost there, the finish line is in sight!", bundle: LanguageManager.bundle)
            default:
                return String(localized: "So close to completing the Quran!", bundle: LanguageManager.bundle)
            }
        }()

        return Text(message)
            .font(.system(size: 12, weight: .medium, design: .rounded))
            .foregroundStyle(Theme.Colors.textSecondary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
    }
}
