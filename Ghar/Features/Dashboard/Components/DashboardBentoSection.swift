import SwiftUI

struct DashboardBentoSection: View {
    let viewModel: DashboardViewModel
    let fastingVM: FastingViewModel
    let sunnahVM: SunnahViewModel?
    let asmaVM: AsmaViewModel
    @Binding var isEditing: Bool

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
    ]

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Stats", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.title2)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        isEditing.toggle()
                    }
                } label: {
                    Text(isEditing
                        ? String(localized: "Done", bundle: LanguageManager.bundle)
                        : String(localized: "Edit", bundle: LanguageManager.bundle))
                        .font(Theme.Typography.callout)
                        .foregroundStyle(Theme.Colors.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Theme.Colors.primary.opacity(0.1))
                        .clipShape(Capsule())
                }
            }

            if isEditing {
                editList
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            LazyVGrid(columns: columns, spacing: 12) {
                if viewModel.isBentoVisible(.khatam) {
                    BentoCard(
                        icon: "book.fill",
                        iconColor: Theme.Colors.primary,
                        title: String(localized: "Khatam", bundle: LanguageManager.bundle),
                        value: khatamValue,
                        subtitle: khatamSubtitle,
                        progress: KhatamViewModel.shared.activePlan?.progress
                    ) {
                        QuranView()
                    }
                }

                if viewModel.isBentoVisible(.quranReading) {
                    BentoCard(
                        icon: "book.pages.fill",
                        iconColor: Theme.Colors.secondary,
                        title: String(localized: "Reading", bundle: LanguageManager.bundle),
                        value: readingValue,
                        subtitle: readingSubtitle,
                        progress: QuranReadingTracker.shared.weekProgress
                    ) {
                        QuranView()
                    }
                }

                if viewModel.isBentoVisible(.asmaAlHusna) {
                    BentoCard(
                        icon: "list.star",
                        iconColor: Theme.Colors.accentWarm,
                        title: String(localized: "99 Names", bundle: LanguageManager.bundle),
                        value: "\(asmaVM.memorizedCount)/99",
                        subtitle: String(localized: "Memorized", bundle: LanguageManager.bundle),
                        progress: asmaVM.memorizationProgress
                    ) {
                        AsmaView()
                    }
                }

                if viewModel.isBentoVisible(.fasting) {
                    BentoCard(
                        icon: "moon.stars.fill",
                        iconColor: Theme.Colors.secondary,
                        title: String(localized: "Fasting", bundle: LanguageManager.bundle),
                        value: fastingValue,
                        subtitle: fastingSubtitle,
                        progress: fastingVM.progress
                    ) {
                        FastingTrackerView()
                    }
                }

                if viewModel.isBentoVisible(.sunnah) {
                    BentoCard(
                        icon: "checkmark.seal.fill",
                        iconColor: Theme.Colors.primary,
                        title: String(localized: "Sunnah", bundle: LanguageManager.bundle),
                        value: sunnahValue,
                        subtitle: String(localized: "Done today", bundle: LanguageManager.bundle),
                        progress: sunnahProgress
                    ) {
                        SunnahTrackerView()
                    }
                }
            }
        }
    }

    private var editList: some View {
        VStack(spacing: 8) {
            ForEach(DashboardViewModel.BentoCard.allCases, id: \.self) { card in
                HStack(spacing: 12) {
                    Image(systemName: card.icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(card.color)
                        .frame(width: 30, height: 30)
                        .background(
                            Circle()
                                .fill(card.color.opacity(0.12))
                        )

                    Text(card.title)
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Spacer()

                    Toggle("", isOn: Binding(
                        get: { viewModel.isBentoVisible(card) },
                        set: { _ in
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                viewModel.toggleBento(card)
                            }
                        }
                    ))
                    .labelsHidden()
                    .tint(Theme.Colors.primary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
            }
        }
        .glassCard(radius: Theme.Radius.lg, padding: 0)
    }

    private var readingValue: String {
        let minutes = QuranReadingTracker.shared.minutesToday
        return "\(minutes) \(String(localized: "min", bundle: LanguageManager.bundle))"
    }

    private var readingSubtitle: String {
        "\(QuranReadingTracker.shared.daysReadThisWeek)/7 \(String(localized: "days this week", bundle: LanguageManager.bundle))"
    }

    private var khatamValue: String {
        if let plan = KhatamViewModel.shared.activePlan {
            return "\(plan.percentComplete)%"
        }
        return "-"
    }

    private var khatamSubtitle: String {
        if let plan = KhatamViewModel.shared.activePlan {
            return "\(plan.daysRemaining)\(String(localized: "d remaining", bundle: LanguageManager.bundle))"
        }
        return String(localized: "No active plan", bundle: LanguageManager.bundle)
    }

    private var fastingValue: String {
        if fastingVM.isRamadan {
            return "\(String(localized: "Day", bundle: LanguageManager.bundle)) \(fastingVM.ramadanDayNumber ?? 1)"
        }
        if fastingVM.daysRemaining > 0 {
            return "\(fastingVM.daysRemaining)"
        }
        return "✓"
    }

    private var fastingSubtitle: String {
        if fastingVM.isRamadan {
            return String(localized: "of Ramadan", bundle: LanguageManager.bundle)
        }
        if fastingVM.daysRemaining > 0 {
            return String(localized: "days to catch up", bundle: LanguageManager.bundle)
        }
        return String(localized: "All caught up", bundle: LanguageManager.bundle)
    }

    private var sunnahValue: String {
        guard let vm = sunnahVM else { return "-" }
        return "\(vm.completedCount)/\(vm.totalCount)"
    }

    private var sunnahProgress: Double? {
        guard let vm = sunnahVM, vm.totalCount > 0 else { return nil }
        return Double(vm.completedCount) / Double(vm.totalCount)
    }
}
