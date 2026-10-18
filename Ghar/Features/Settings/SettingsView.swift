import SwiftUI

struct SettingsView: View {
    @State private var viewModel = SettingsViewModel()
    @State private var qadaVM = MissedPrayersViewModel()
    @Environment(PrayerTimesViewModel.self) private var prayerViewModel
    @AppStorage("selectedAppTheme") private var selectedTheme: String = AppTheme.emerald.rawValue
    @AppStorage("appLanguage") private var appLanguage: String = AppLanguage.system.rawValue
    @State private var hijriAdjustment = HijriDateHelper.adjustmentDays
    @State private var hadithNotifEnabled = HadithNotificationManager.shared.isEnabled
    @State private var hadithNotifTime = Calendar.current.date(
        from: DateComponents(
            hour: HadithNotificationManager.shared.hour,
            minute: HadithNotificationManager.shared.minute
        )
    ) ?? Date()

    var body: some View {
        NavigationStack {
            List {
                mosqueSection
                languageSection
                notificationsSection
                hadithNotifSection
                qadaSection
                hijriSection
                appearanceSection
                supportSection
                creditsSection

                Section {
                    VStack(spacing: 6) {
                        Text("made by sny", bundle: LanguageManager.bundle)
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(Theme.Colors.textSecondary)
                            .tracking(1.5)

                        Text(viewModel.appVersion)
                            .font(.system(size: 10, weight: .regular, design: .monospaced))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Theme.Colors.background.ignoresSafeArea())
            .navigationTitle(String(localized: "Settings", bundle: LanguageManager.bundle))
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var mosqueSection: some View {
        Section {
            if prayerViewModel.hasSelectedMosque {
                ForEach(Array(prayerViewModel.savedMosques.enumerated()), id: \.element.id) { index, mosque in
                    Button {
                        prayerViewModel.switchToMosque(at: index)
                    } label: {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(index == prayerViewModel.currentMosqueIndex
                                          ? Theme.Colors.primary.gradient
                                          : Theme.Colors.textTertiary.opacity(0.3).gradient)
                                    .frame(width: 30, height: 30)

                                Image("mosque-02")
                                    .renderingMode(.template)
                                    .resizable()
                                    .interpolation(.high)
                                    .antialiased(true)
                                    .scaledToFit()
                                    .frame(width: 16, height: 16)
                                    .foregroundStyle(.white)
                            }

                            VStack(alignment: .leading, spacing: 1) {
                                Text(prayerViewModel.nameIsArabic(mosque.name)
                                     ? prayerViewModel.translateArabicName(mosque.name)
                                     : mosque.name)
                                    .font(.system(size: 15, weight: .regular))
                                    .foregroundStyle(Theme.Colors.textPrimary)
                                    .lineLimit(1)

                                if index == prayerViewModel.currentMosqueIndex {
                                    Text("Active", bundle: LanguageManager.bundle)
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(Theme.Colors.primary)
                                }
                            }

                            Spacer()

                            if index == prayerViewModel.currentMosqueIndex {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(Theme.Colors.primary)
                            }
                        }
                    }
                }

                NavigationLink(destination: MosqueSearchView(viewModel: prayerViewModel)) {
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Theme.Colors.secondary.gradient)
                                .frame(width: 30, height: 30)

                            Image(systemName: "plus")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                        }

                        Text("Add Another Mosque", bundle: LanguageManager.bundle)
                            .font(.system(size: 15, weight: .regular))
                            .foregroundStyle(Theme.Colors.primary)
                    }
                }
            } else {
                NavigationLink(destination: MosqueSearchView(viewModel: prayerViewModel)) {
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Theme.Colors.primary.gradient)
                                .frame(width: 30, height: 30)

                            Image("mosque-02")
                                .renderingMode(.template)
                                .resizable()
                                .interpolation(.high)
                                .antialiased(true)
                                .scaledToFit()
                                .frame(width: 16, height: 16)
                                .foregroundStyle(.white)
                        }

                        VStack(alignment: .leading, spacing: 1) {
                            Text("No Mosque Selected", bundle: LanguageManager.bundle)
                                .font(.system(size: 16, weight: .regular))
                                .foregroundStyle(Theme.Colors.textPrimary)

                            Text("Tap to connect", bundle: LanguageManager.bundle)
                                .font(.system(size: 12, weight: .regular))
                                .foregroundStyle(Theme.Colors.textTertiary)
                        }
                    }
                }
            }
        } header: {
            HStack {
                Text("Mosque", bundle: LanguageManager.bundle)
                if prayerViewModel.hasSelectedMosque {
                    Spacer()
                    Text("Powered by Mawaqit", bundle: LanguageManager.bundle)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }
        }
    }

    private var notificationsSection: some View {
        Section {
            Toggle(isOn: Binding(
                get: { viewModel.pushNotificationsEnabled },
                set: { newValue in
                    viewModel.pushNotificationsEnabled = newValue
                    prayerViewModel.updateNotifications(isEnabled: newValue)
                }
            )) {
                SettingsRowView(
                    icon: "bell.fill",
                    color: .red,
                    title: String(localized: "Prayer Notifications", bundle: LanguageManager.bundle),
                    subtitle: String(localized: "Adhan & iqama alerts", bundle: LanguageManager.bundle)
                )
            }
            .tint(Theme.Colors.primary)

            Picker(selection: Binding(
                get: { viewModel.selectedAdhan },
                set: { newValue in
                    viewModel.selectedAdhan = newValue
                    viewModel.stopPreview()
                }
            )) {
                ForEach(AdhanSound.allCases) { sound in
                    Text(sound.displayName).tag(sound)
                }
            } label: {
                SettingsRowView(
                    icon: "speaker.wave.3.fill",
                    color: Theme.Colors.primary,
                    title: String(localized: "Muezzin", bundle: LanguageManager.bundle)
                )
            }

            if viewModel.selectedAdhan.isCustom {
                Button {
                    if viewModel.isAdhanPreviewPlaying {
                        viewModel.stopPreview()
                    } else {
                        viewModel.previewAdhan(sound: viewModel.selectedAdhan)
                    }
                } label: {
                    SettingsRowView(
                        icon: viewModel.isAdhanPreviewPlaying ? "stop.fill" : "play.fill",
                        color: .orange,
                        title: viewModel.isAdhanPreviewPlaying ? String(localized: "Stop Preview", bundle: LanguageManager.bundle) : String(localized: "Preview Adhan", bundle: LanguageManager.bundle)
                    )
                }
            }

            Picker(selection: Binding(
                get: { viewModel.selectedFajrAdhan },
                set: { newValue in
                    viewModel.selectedFajrAdhan = newValue
                    viewModel.stopPreview()
                }
            )) {
                ForEach(FajrAdhanSound.allCases) { sound in
                    Text(sound.displayName).tag(sound)
                }
            } label: {
                SettingsRowView(
                    icon: "moon.haze.fill",
                    color: .indigo,
                    title: String(localized: "Fajr Adhan", bundle: LanguageManager.bundle)
                )
            }

            if viewModel.selectedFajrAdhan == .fajrSpecial {
                Button {
                    if viewModel.isFajrPreviewPlaying {
                        viewModel.stopPreview()
                    } else {
                        viewModel.previewFajrAdhan()
                    }
                } label: {
                    SettingsRowView(
                        icon: viewModel.isFajrPreviewPlaying ? "stop.fill" : "play.fill",
                        color: .indigo,
                        title: viewModel.isFajrPreviewPlaying ? String(localized: "Stop Preview", bundle: LanguageManager.bundle) : String(localized: "Preview Fajr Adhan", bundle: LanguageManager.bundle)
                    )
                }
            }
        } header: {
            Text("Prayer Notifications", bundle: LanguageManager.bundle)
        }
    }

    private var hadithNotifSection: some View {
        Section {
            Toggle(isOn: Binding(
                get: { hadithNotifEnabled },
                set: { newValue in
                    hadithNotifEnabled = newValue
                    HadithNotificationManager.shared.isEnabled = newValue
                    Task {
                        if newValue {
                            _ = try? await NotificationManager.shared.requestAuthorization()
                        }
                        await HadithNotificationManager.shared.reschedule()
                    }
                }
            )) {
                SettingsRowView(
                    icon: "quote.opening",
                    color: Theme.Colors.accentWarm,
                    title: String(localized: "Hadith of the day", bundle: LanguageManager.bundle),
                    subtitle: String(localized: "A short daily hadith, never repeated", bundle: LanguageManager.bundle)
                )
            }
            .tint(Theme.Colors.primary)

            if hadithNotifEnabled {
                DatePicker(
                    selection: Binding(
                        get: { hadithNotifTime },
                        set: { newValue in
                            hadithNotifTime = newValue
                            let comps = Calendar.current.dateComponents([.hour, .minute], from: newValue)
                            HadithNotificationManager.shared.hour = comps.hour ?? 10
                            HadithNotificationManager.shared.minute = comps.minute ?? 0
                            Task {
                                await HadithNotificationManager.shared.reschedule()
                            }
                        }
                    ),
                    displayedComponents: .hourAndMinute
                ) {
                    SettingsRowView(
                        icon: "clock.fill",
                        color: Theme.Colors.secondary,
                        title: String(localized: "Delivery time", bundle: LanguageManager.bundle)
                    )
                }
            }
        } header: {
            Text("Daily Hadith", bundle: LanguageManager.bundle)
        } footer: {
            Text("The same hadith as on your home screen, drawn from all collections. It changes at the chosen time and is never repeated for 90 days.", bundle: LanguageManager.bundle)
        }
    }

    private var qadaSection: some View {
        Section {
            Toggle(isOn: Binding(
                get: { qadaVM.isAutoAccumulationActive },
                set: { qadaVM.isAutoAccumulationActive = $0 }
            )) {
                SettingsRowView(
                    icon: "clock.arrow.circlepath",
                    color: .orange,
                    title: String(localized: "Auto-Accumulation", bundle: LanguageManager.bundle),
                    subtitle: String(localized: "Auto-add missed prayers to Qada", bundle: LanguageManager.bundle)
                )
            }
            .tint(Theme.Colors.primary)
        } header: {
            Text("Qada Tracker", bundle: LanguageManager.bundle)
        }
    }

    private var languageSection: some View {
        Section {
            ForEach(AppLanguage.allCases) { lang in
                let isSelected = appLanguage == lang.rawValue
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        appLanguage = lang.rawValue
                        LanguageManager.shared.update(to: lang)
                    }
                } label: {
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(isSelected
                                      ? Theme.Colors.primary.gradient
                                      : Theme.Colors.textTertiary.opacity(0.15).gradient)
                                .frame(width: 30, height: 30)

                            if lang == .system {
                                Image(systemName: "globe")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(isSelected ? .white : Theme.Colors.textSecondary)
                            } else {
                                Text(lang.flag)
                                    .font(.system(size: 16))
                            }
                        }

                        Text(lang.displayName)
                            .font(.system(size: 15, weight: isSelected ? .semibold : .regular, design: .rounded))
                            .foregroundStyle(Theme.Colors.textPrimary)

                        Spacer()

                        if isSelected {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(Theme.Colors.primary)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        } header: {
            Text("Language", bundle: LanguageManager.bundle)
        }
    }

    private var hijriSection: some View {
        Section {
            HStack {
                Image(systemName: "moon.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(Theme.Colors.secondary)

                Text("Hijri date adjustment", bundle: LanguageManager.bundle)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Spacer()

                Text(hijriAdjustment > 0 ? "+\(hijriAdjustment)" : "\(hijriAdjustment)")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(hijriAdjustment == 0 ? Theme.Colors.textTertiary : Theme.Colors.primary)
                    .frame(minWidth: 26)

                Stepper("", value: $hijriAdjustment, in: -2...2)
                    .labelsHidden()
                    .onChange(of: hijriAdjustment) { _, newValue in
                        HijriDateHelper.setAdjustment(newValue)
                        Task {
                            await prayerViewModel.refreshNotificationSchedule()
                        }
                    }
            }
        } header: {
            Text("Hijri Calendar", bundle: LanguageManager.bundle)
        } footer: {
            Text("The Hijri date depends on the moon sighting and can differ by a day or two between countries. If the date shown in the app doesn't match your local mosque, shift it by −1 or +1 to align the calendar, events and fasting days.", bundle: LanguageManager.bundle)
        }
    }

    private var appearanceSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                SettingsRowView(
                    icon: "paintpalette.fill",
                    color: Theme.Colors.primary,
                    title: String(localized: "Theme Color", bundle: LanguageManager.bundle)
                )

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 14) {
                    ForEach(AppTheme.allCases) { theme in
                        let isSelected = selectedTheme == theme.rawValue
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                                selectedTheme = theme.rawValue
                                AppTheme.setCurrent(theme)
                            }
                        } label: {
                            VStack(spacing: 5) {
                                ZStack {
                                    Circle()
                                        .fill(theme.color)
                                        .frame(width: 36, height: 36)
                                        .shadow(color: theme.color.opacity(isSelected ? 0.5 : 0), radius: 8, y: 2)

                                    if isSelected {
                                        Circle()
                                            .strokeBorder(.white.opacity(0.9), lineWidth: 2.5)
                                            .frame(width: 36, height: 36)

                                        Image(systemName: "checkmark")
                                            .font(.system(size: 11, weight: .bold))
                                            .foregroundStyle(.white)
                                    }
                                }
                                .scaleEffect(isSelected ? 1.1 : 1.0)

                                Text(theme.displayName)
                                    .font(.system(size: 9, weight: isSelected ? .bold : .medium, design: .rounded))
                                    .foregroundStyle(isSelected ? Theme.Colors.textPrimary : Theme.Colors.textTertiary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Toggle(isOn: Binding(
                get: { viewModel.isDarkModeForced },
                set: { viewModel.isDarkModeForced = $0 }
            )) {
                SettingsRowView(
                    icon: "moon.stars.fill",
                    color: .purple,
                    title: String(localized: "Force Dark Mode", bundle: LanguageManager.bundle),
                    subtitle: String(localized: "Always use dark theme", bundle: LanguageManager.bundle)
                )
            }
            .tint(Theme.Colors.primary)
        } header: {
            Text("Appearance", bundle: LanguageManager.bundle)
        }
    }

    private var supportSection: some View {
        Section {
            Link(destination: URL(string: "https://alghar.app")!) {
                HStack {
                    SettingsRowView(
                        icon: "globe",
                        color: Theme.Colors.primary,
                        title: String(localized: "Website", bundle: LanguageManager.bundle),
                        subtitle: "alghar.app"
                    )
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }

            Button { viewModel.openMailApp() } label: {
                HStack {
                    SettingsRowView(
                        icon: "envelope.fill",
                        color: .blue,
                        title: String(localized: "Contact Support", bundle: LanguageManager.bundle)
                    )
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }

            Button { viewModel.openAppStoreReview() } label: {
                HStack {
                    SettingsRowView(
                        icon: "star.fill",
                        color: .yellow,
                        title: String(localized: "Rate Ghar", bundle: LanguageManager.bundle)
                    )
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }

            Button { viewModel.openPrivacyPolicy() } label: {
                HStack {
                    SettingsRowView(
                        icon: "hand.raised.fill",
                        color: Theme.Colors.primaryLight,
                        title: String(localized: "Privacy Policy", bundle: LanguageManager.bundle)
                    )
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }
        } header: {
            Text("Support & Community", bundle: LanguageManager.bundle)
        }
    }

    private var creditsSection: some View {
        Section {
            creditRow(title: String(localized: "Prayer Times", bundle: LanguageManager.bundle), detail: "Mawaqit", icon: "clock.fill", color: Theme.Colors.primary)
            creditRow(title: String(localized: "Quran text & audio", bundle: LanguageManager.bundle), detail: "AlQuran Cloud", icon: "book.fill", color: Theme.Colors.primary)
            creditRow(title: String(localized: "Quran Translation", bundle: LanguageManager.bundle), detail: "Sahih International", icon: "text.book.closed.fill", color: Theme.Colors.secondary)
            creditRow(title: String(localized: "Hadiths", bundle: LanguageManager.bundle), detail: "hadith-api (fawazahmed0)", icon: "books.vertical.fill", color: Theme.Colors.secondary)
            creditRow(title: String(localized: "Duas", bundle: LanguageManager.bundle), detail: "UmmahAPI", icon: "hand.raised.fill", color: .indigo)
            creditRow(title: String(localized: "Islamic Calendar", bundle: LanguageManager.bundle), detail: "AlAdhan API", icon: "calendar", color: .teal)
            creditRow(title: String(localized: "Nisab prices", bundle: LanguageManager.bundle), detail: "IslamicAPI", icon: "dollarsign.circle.fill", color: Theme.Colors.success)
            creditRow(title: String(localized: "Asma Al-Husna Audio", bundle: LanguageManager.bundle), detail: "ElevenLabs", icon: "waveform", color: .pink)
        } header: {
            Text("Credits & Acknowledgments", bundle: LanguageManager.bundle)
        }
    }

    private func creditRow(title: String, detail: String, icon: String, color: Color) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(color.gradient)
                    .frame(width: 30, height: 30)

                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text(detail)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
        }
    }

}

#Preview {
    SettingsView()
        .environment(PrayerTimesViewModel())
}
