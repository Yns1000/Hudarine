import SwiftUI

struct MissedPrayersView: View {
    @State private var viewModel = MissedPrayersViewModel()
    @State private var showResetAlert = false
    @State private var showOnboarding = false
    @State private var setupDaysText = ""
    @State private var setupMode: AddMode = .days
    @State private var setupStartDate = Date()
    @State private var setupEndDate = Date()
    @AppStorage("hasSeenQadaOnboarding") private var hasSeenQadaOnboarding = false

    private let prayerInfo: [(name: String, icon: String, colors: [Color])] = [
        ("Fajr", "moon.haze.fill", [Theme.Colors.primaryDark, Theme.Colors.primary]),
        ("Dhuhr", "sun.max.fill", [Theme.Colors.primary, Theme.Colors.primaryLight]),
        ("Asr", "sun.haze.fill", [Theme.Colors.primaryLight, Theme.Colors.accent]),
        ("Maghrib", "sunset.fill", [Theme.Colors.accentWarm, Theme.Colors.secondary]),
        ("Isha", "moon.stars.fill", [Theme.Colors.primaryDark, Theme.Colors.primary])
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Spacing.lg) {
                if viewModel.hasData {
                    trackerContent
                } else {
                    setupContent
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.top, Theme.Spacing.sm)
            .padding(.bottom, 120)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.Colors.background.ignoresSafeArea())
        .navigationTitle(String(localized: "Missed Prayers", bundle: LanguageManager.bundle))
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
                                viewModel.showAddSheet = true
                            } label: {
                                Label(String(localized: "Add More Days", bundle: LanguageManager.bundle), systemImage: "plus.circle")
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
            if !hasSeenQadaOnboarding {
                showOnboarding = true
                hasSeenQadaOnboarding = true
            }
        }
        .sheet(isPresented: $showOnboarding) {
            MissedPrayersOnboardingView()
        }
        .alert(String(localized: "Reset All Progress", bundle: LanguageManager.bundle), isPresented: $showResetAlert) {
            Button(String(localized: "Cancel", bundle: LanguageManager.bundle), role: .cancel) {}
            Button(String(localized: "Reset", bundle: LanguageManager.bundle), role: .destructive) {
                withAnimation { viewModel.reset() }
            }
        } message: {
            Text("This will erase all your Qada tracking data. This action cannot be undone.", bundle: LanguageManager.bundle)
        }
        .sheet(isPresented: $viewModel.showAddSheet) {
            AddMissedPrayersSheet(viewModel: viewModel)
        }
    }

    private var accumulationToggle: some View {
        VStack(spacing: Theme.Spacing.sm) {
            HStack {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.Colors.accentWarm)
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Auto-Accumulation", bundle: LanguageManager.bundle)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Text("Automatically adds missed prayers when their time passes", bundle: LanguageManager.bundle)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }

                Spacer()

                Toggle("", isOn: Binding(
                    get: { viewModel.isAutoAccumulationActive },
                    set: { viewModel.isAutoAccumulationActive = $0 }
                ))
                .tint(Theme.Colors.accentWarm)
                .labelsHidden()
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, 12)
            .glassCard(radius: Theme.Radius.lg, padding: 0)

            if viewModel.isAutoAccumulationActive {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.Colors.accentWarm)
                        .padding(.top, 1)

                    Text("Do not use during menstruation, prayers missed in that period do not need to be made up.", bundle: LanguageManager.bundle)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
                .padding(.horizontal, 4)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.isAutoAccumulationActive)
    }

    private var trackerContent: some View {
        VStack(spacing: Theme.Spacing.lg) {
            QadaProgressHeader(
                progress: viewModel.globalProgress,
                totalRemaining: viewModel.data.totalRemaining,
                totalCompleted: viewModel.data.totalCompleted
            )

            accumulationToggle

            fullDayButton

            VStack(spacing: Theme.Spacing.sm) {
                ForEach(prayerInfo, id: \.name) { prayer in
                    MissedPrayerCard(
                        name: prayer.name,
                        icon: prayer.icon,
                        remaining: viewModel.remaining(for: prayer.name),
                        gradientColors: prayer.colors,
                        onDecrement: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                viewModel.decrementPrayer(prayer.name)
                            }
                        },
                        onIncrement: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                viewModel.incrementPrayer(prayer.name)
                            }
                        }
                    )
                }
            }

            infoFooter
        }
    }

    private var fullDayButton: some View {
        Button {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                viewModel.decrementFullDay()
            }
        } label: {
            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 20, weight: .semibold))
                Text("Complete Full Day", bundle: LanguageManager.bundle)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .fill(
                        viewModel.canDecrementFullDay
                            ? LinearGradient(
                                colors: [Theme.Colors.accentWarm, Theme.Colors.secondary],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                            : LinearGradient(
                                colors: [Theme.Colors.surfaceSecondary, Theme.Colors.surfaceSecondary],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                    )
            )
        }
        .disabled(!viewModel.canDecrementFullDay)
    }

    private var setupComputedDays: Int {
        switch setupMode {
        case .days:
            return Int(setupDaysText) ?? 0
        case .dates:
            let calendar = Calendar.current
            let comps = calendar.dateComponents([.day], from: calendar.startOfDay(for: setupStartDate), to: calendar.startOfDay(for: setupEndDate))
            return max(0, (comps.day ?? 0) + 1)
        }
    }

    private var setupIsValid: Bool {
        setupComputedDays > 0
    }

    private var setupContent: some View {
        VStack(spacing: Theme.Spacing.xl) {
            Spacer().frame(height: Theme.Spacing.xxl)

            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Theme.Colors.accentWarm.opacity(0.15), Theme.Colors.accentWarm.opacity(0.05)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 120, height: 120)

                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 48, weight: .light))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Theme.Colors.accentWarm, Theme.Colors.secondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }

            VStack(spacing: Theme.Spacing.md) {
                Text("Start Your Qada Journey", bundle: LanguageManager.bundle)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("Enter the number of days you need to make up. Each day adds 5 prayers (Fajr, Dhuhr, Asr, Maghrib, Isha).", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Theme.Spacing.lg)
            }

            VStack(spacing: Theme.Spacing.md) {
                Picker("Mode", selection: $setupMode) {
                    ForEach(AddMode.allCases, id: \.self) { m in
                        Text(m.label).tag(m)
                    }
                }
                .pickerStyle(.segmented)

                if setupMode == .days {
                    HStack {
                        Image(systemName: "calendar")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Theme.Colors.textTertiary)

                        TextField(String(localized: "Number of days", bundle: LanguageManager.bundle), text: $setupDaysText)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Theme.Colors.textPrimary)
                            .keyboardType(.numberPad)
                    }
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.vertical, 14)
                    .glassCard(radius: Theme.Radius.md, padding: 0)
                } else {
                    VStack(spacing: Theme.Spacing.sm) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Start Date", bundle: LanguageManager.bundle)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(Theme.Colors.textTertiary)

                            DatePicker("", selection: $setupStartDate, in: ...Date(), displayedComponents: .date)
                                .datePickerStyle(.compact)
                                .labelsHidden()
                                .tint(Theme.Colors.primary)
                        }
                        .padding(.horizontal, Theme.Spacing.md)
                        .padding(.vertical, 12)
                        .glassCard(radius: Theme.Radius.md, padding: 0)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("End Date", bundle: LanguageManager.bundle)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(Theme.Colors.textTertiary)

                            DatePicker("", selection: $setupEndDate, in: ...Date(), displayedComponents: .date)
                                .datePickerStyle(.compact)
                                .labelsHidden()
                                .tint(Theme.Colors.primary)
                        }
                        .padding(.horizontal, Theme.Spacing.md)
                        .padding(.vertical, 12)
                        .glassCard(radius: Theme.Radius.md, padding: 0)
                    }
                }

                if setupIsValid {
                    VStack(spacing: 4) {
                        Text("\(setupComputedDays) \(setupComputedDays == 1 ? String(localized: "day", bundle: LanguageManager.bundle) : String(localized: "days", bundle: LanguageManager.bundle))")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.Colors.accentWarm)

                        Text("\(setupComputedDays * 5) \(String(localized: "prayers will be added", bundle: LanguageManager.bundle))")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
                }

                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                        if setupMode == .days {
                            viewModel.addDays(setupComputedDays)
                            setupDaysText = ""
                        } else {
                            viewModel.addPrayersByDateRange(startDate: setupStartDate, endDate: setupEndDate)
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
                                        colors: [Theme.Colors.accentWarm, Theme.Colors.secondary],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                        )
                }
                .disabled(!setupIsValid)
                .opacity(setupIsValid ? 1 : 0.5)

                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.Colors.accentWarm)
                        .padding(.top, 1)

                    Text("Do not include days of menstruation, prayers missed during that period do not need to be made up.", bundle: LanguageManager.bundle)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, Theme.Spacing.md)
            .animation(.easeInOut(duration: 0.2), value: setupMode)
            .animation(.easeInOut(duration: 0.2), value: setupIsValid)
        }
    }

    private var infoFooter: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle")
                .font(.system(size: 13))
                .foregroundStyle(Theme.Colors.textTertiary)
                .padding(.top, 1)

            Text(String(localized: "Use − to mark a make-up prayer done and + to add a missed one. \"Complete Full Day\" removes one from each prayer at once.", bundle: LanguageManager.bundle))
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textTertiary)
        }
        .padding(Theme.Spacing.md)
    }
}
