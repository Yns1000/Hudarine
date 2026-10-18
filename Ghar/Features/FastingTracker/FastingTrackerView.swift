import SwiftUI

struct FastingTrackerView: View {
    @State private var viewModel = FastingViewModel()
    @State private var showResetAlert = false
    @State private var showOnboarding = false
    @State private var showAddSheet = false
    @State private var addDaysText = ""
    @AppStorage("hasSeenFastingOnboarding") private var hasSeenFastingOnboarding = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Spacing.lg) {
                if viewModel.hasData {
                    trackerContent
                } else {
                    emptyContent
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.top, Theme.Spacing.sm)
            .padding(.bottom, 120)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.Colors.background.ignoresSafeArea())
        .navigationTitle(String(localized: "Fasting Tracker", bundle: LanguageManager.bundle))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 8) {
                    Button {
                        showOnboarding = true
                    } label: {
                        Image(systemName: "info.circle")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Theme.Colors.primary)
                            .frame(width: 34, height: 34)
                            .background(Theme.Colors.primary.opacity(0.1))
                            .clipShape(Circle())
                    }

                    if viewModel.hasData {
                        Menu {
                            Button {
                                showAddSheet = true
                            } label: {
                                Label(String(localized: "Add Missed Days", bundle: LanguageManager.bundle), systemImage: "plus.circle")
                            }

                            Button(role: .destructive) {
                                showResetAlert = true
                            } label: {
                                Label(String(localized: "Reset All", bundle: LanguageManager.bundle), systemImage: "trash")
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Theme.Colors.primary)
                                .frame(width: 34, height: 34)
                                .background(Theme.Colors.primary.opacity(0.1))
                                .clipShape(Circle())
                        }
                    }
                }
            }
        }
        .onAppear {
            if !hasSeenFastingOnboarding {
                showOnboarding = true
                hasSeenFastingOnboarding = true
            }
        }
        .sheet(isPresented: $showOnboarding) {
            FastingOnboardingView()
        }
        .alert(String(localized: "Reset All Progress", bundle: LanguageManager.bundle), isPresented: $showResetAlert) {
            Button(String(localized: "Cancel", bundle: LanguageManager.bundle), role: .cancel) {}
            Button(String(localized: "Reset", bundle: LanguageManager.bundle), role: .destructive) {
                withAnimation { viewModel.reset() }
            }
        } message: {
            Text("This will erase all your fasting tracker data. This action cannot be undone.", bundle: LanguageManager.bundle)
        }
        .sheet(isPresented: $showAddSheet) {
            addDaysSheet
        }
    }

    private var trackerContent: some View {
        VStack(spacing: Theme.Spacing.lg) {
            if viewModel.isRamadan, let day = viewModel.ramadanDayNumber {
                ramadanBanner(day: day)
            }

            FastingProgressCircle(
                progress: viewModel.progress,
                daysRemaining: viewModel.daysRemaining,
                totalMissed: viewModel.data.totalMissed,
                totalMadeUp: viewModel.data.totalMadeUp
            )

            HStack(spacing: Theme.Spacing.md) {
                FastingActionButton(
                    title: String(localized: "Missed Day", bundle: LanguageManager.bundle),
                    icon: "plus.circle.fill",
                    gradientColors: [Theme.Colors.accentWarm, Theme.Colors.accentWarm.opacity(0.8)],
                    isDisabled: false
                ) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        viewModel.addMissedDay()
                    }
                }

                FastingActionButton(
                    title: String(localized: "Caught Up", bundle: LanguageManager.bundle),
                    icon: "checkmark.circle.fill",
                    gradientColors: [Theme.Colors.secondary, Theme.Colors.success],
                    isDisabled: viewModel.daysRemaining == 0
                ) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        viewModel.catchUpDay()
                    }
                }
            }

            if !viewModel.isRamadan && viewModel.daysRemaining > 0 {
                countdownSection
            }

            remindersToggle

            if !viewModel.recentLogs.isEmpty {
                recentHistory
            }

            infoFooter
        }
    }

    private func ramadanBanner(day: Int) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "moon.stars.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Theme.Colors.secondary, Theme.Colors.accentWarm],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            VStack(alignment: .leading, spacing: 2) {
                Text("Ramadan Mubarak", bundle: LanguageManager.bundle)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("\(String(localized: "Day", bundle: LanguageManager.bundle)) \(day) \(String(localized: "of", bundle: LanguageManager.bundle)) 30")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }

            Spacer()

            Text("\(day)/30")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.secondary)
        }
        .padding(Theme.Spacing.md)
        .glassCard(radius: Theme.Radius.lg, padding: 0)
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Theme.Colors.secondary.opacity(0.4), Theme.Colors.accentWarm.opacity(0.1)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
    }

    private var countdownSection: some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "hourglass")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.Colors.accentWarm)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text("Next Ramadan", bundle: LanguageManager.bundle)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("≈ \(viewModel.daysUntilNextRamadan) \(String(localized: "days away", bundle: LanguageManager.bundle))")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }

            Spacer()

            let pace = viewModel.daysRemaining > 0 && viewModel.daysUntilNextRamadan > 0
                ? max(1, viewModel.daysUntilNextRamadan / viewModel.daysRemaining)
                : 0
            if pace > 0 {
                Text("\(String(localized: "1 day every", bundle: LanguageManager.bundle)) \(pace) \(String(localized: "days", bundle: LanguageManager.bundle))")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Theme.Colors.secondary.opacity(0.1))
                    .clipShape(Capsule())
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 12)
        .glassCard(radius: Theme.Radius.lg, padding: 0)
    }

    private var remindersToggle: some View {
        HStack {
            Image(systemName: "bell.badge")
                .font(.system(size: 16))
                .foregroundStyle(Theme.Colors.secondary)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text("Monthly Reminders", bundle: LanguageManager.bundle)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("Get reminded on the 1st of each month", bundle: LanguageManager.bundle)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { viewModel.monthlyRemindersEnabled },
                set: { viewModel.monthlyRemindersEnabled = $0 }
            ))
            .tint(Theme.Colors.secondary)
            .labelsHidden()
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 12)
        .glassCard(radius: Theme.Radius.lg, padding: 0)
    }

    private var recentHistory: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("Recent Activity", bundle: LanguageManager.bundle)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.textPrimary)
                .padding(.horizontal, 4)

            VStack(spacing: 6) {
                ForEach(viewModel.recentLogs) { log in
                    HStack(spacing: Theme.Spacing.sm) {
                        Circle()
                            .fill(log.type == .madeUp ? Theme.Colors.success : Theme.Colors.accentWarm)
                            .frame(width: 8, height: 8)

                        Text(log.type == .madeUp ? String(localized: "Caught up", bundle: LanguageManager.bundle) : String(localized: "Missed day", bundle: LanguageManager.bundle))
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(Theme.Colors.textPrimary)

                        Spacer()

                        Text(log.date, format: .dateTime.day().month(.abbreviated).hour().minute())
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }
                    .padding(.horizontal, Theme.Spacing.sm)
                    .padding(.vertical, 8)
                }
            }
            .padding(Theme.Spacing.sm)
            .glassCard(radius: Theme.Radius.md, padding: 0)
        }
    }

    private var infoFooter: some View {
        VStack(spacing: Theme.Spacing.sm) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.Colors.accentWarm)
                    .padding(.top, 1)

                Text("Days missed due to menstruation must be made up make sure to include them in your count.", bundle: LanguageManager.bundle)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "info.circle")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.Colors.textTertiary)
                    .padding(.top, 1)

                Text("Tap \"Missed Day\" when you couldn't fast and \"Caught Up\" when you make up a day. Monthly reminders help you stay on track.", bundle: LanguageManager.bundle)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
        }
        .padding(Theme.Spacing.md)
    }

    private var emptyContent: some View {
        VStack(spacing: Theme.Spacing.xl) {
            Spacer().frame(height: Theme.Spacing.xxl)

            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Theme.Colors.secondary.opacity(0.15), Theme.Colors.secondary.opacity(0.05)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 120, height: 120)

                Image(systemName: "moon.stars")
                    .font(.system(size: 48, weight: .light))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Theme.Colors.secondary, Theme.Colors.accentWarm],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }

            VStack(spacing: Theme.Spacing.md) {
                Text("Fasting Tracker", bundle: LanguageManager.bundle)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("Track missed fasting days and catch up before the next Ramadan. Add missed days to start your journey.", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Theme.Spacing.lg)
            }

            VStack(spacing: Theme.Spacing.md) {
                HStack {
                    Image(systemName: "calendar")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Theme.Colors.textTertiary)

                    TextField(String(localized: "Number of days", bundle: LanguageManager.bundle), text: $addDaysText)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Theme.Colors.textPrimary)
                        .keyboardType(.numberPad)
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.vertical, 14)
                .glassCard(radius: Theme.Radius.md, padding: 0)

                if let days = Int(addDaysText), days > 0 {
                    Text("\(days) \(String(localized: "days to catch up", bundle: LanguageManager.bundle))")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.secondary)
                        .transition(.opacity.combined(with: .scale(scale: 0.95)))
                        .animation(.easeInOut(duration: 0.2), value: addDaysText)
                }

                Button {
                    if let days = Int(addDaysText), days > 0 {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                            viewModel.addMissedDays(days)
                            addDaysText = ""
                        }
                    }
                } label: {
                    Text("Begin Tracking", bundle: LanguageManager.bundle)
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Theme.Colors.secondary, Theme.Colors.accentWarm],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                        )
                }
                .disabled(Int(addDaysText) == nil || (Int(addDaysText) ?? 0) <= 0)
                .opacity((Int(addDaysText) ?? 0) > 0 ? 1 : 0.5)

                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.Colors.accentWarm)
                        .padding(.top, 1)

                    Text("Days missed due to menstruation must be made up make sure to include them in your count.", bundle: LanguageManager.bundle)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, Theme.Spacing.md)
        }
    }

    private var addDaysSheet: some View {
        NavigationStack {
            VStack(spacing: Theme.Spacing.lg) {
                Spacer().frame(height: Theme.Spacing.md)

                ZStack {
                    Circle()
                        .fill(Theme.Colors.secondary.opacity(0.1))
                        .frame(width: 80, height: 80)

                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 36, weight: .light))
                        .foregroundStyle(Theme.Colors.secondary)
                }

                Text("How many additional days?", bundle: LanguageManager.bundle)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                HStack {
                    Image(systemName: "calendar")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Theme.Colors.textTertiary)

                    TextField(String(localized: "Number of days", bundle: LanguageManager.bundle), text: $addDaysText)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Theme.Colors.textPrimary)
                        .keyboardType(.numberPad)
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.vertical, 14)
                .glassCard(radius: Theme.Radius.md, padding: 0)
                .padding(.horizontal, Theme.Spacing.lg)

                Button {
                    if let days = Int(addDaysText), days > 0 {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                            viewModel.addMissedDays(days)
                            addDaysText = ""
                            showAddSheet = false
                        }
                    }
                } label: {
                    Text("Add Days", bundle: LanguageManager.bundle)
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Theme.Colors.secondary, Theme.Colors.accentWarm],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                        )
                }
                .disabled(Int(addDaysText) == nil || (Int(addDaysText) ?? 0) <= 0)
                .opacity((Int(addDaysText) ?? 0) > 0 ? 1 : 0.5)
                .padding(.horizontal, Theme.Spacing.lg)

                Spacer()
            }
            .background(Theme.Colors.background.ignoresSafeArea())
            .navigationTitle(String(localized: "Add Missed Days", bundle: LanguageManager.bundle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(String(localized: "Cancel", bundle: LanguageManager.bundle)) {
                        addDaysText = ""
                        showAddSheet = false
                    }
                    .foregroundStyle(Theme.Colors.primary)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(String(localized: "OK", bundle: LanguageManager.bundle)) {
                        UIApplication.shared.sendAction(
                            #selector(UIResponder.resignFirstResponder),
                            to: nil, from: nil, for: nil
                        )
                    }
                    .font(.system(size: 15, weight: .semibold))
                }
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }
}
