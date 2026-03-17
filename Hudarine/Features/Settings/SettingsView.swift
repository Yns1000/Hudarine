import SwiftUI

struct SettingsView: View {
    @State private var viewModel = SettingsViewModel()
    @State private var qadaVM = MissedPrayersViewModel()
    @Environment(PrayerTimesViewModel.self) private var prayerViewModel
    @AppStorage("selectedAppTheme") private var selectedTheme: String = AppTheme.emerald.rawValue

    var body: some View {
        NavigationStack {
            List {
                mosqueSection
                notificationsSection
                qadaSection
                appearanceSection
                supportSection
                creditsSection
                developerSection

                Section {
                    VStack(spacing: 6) {
                        Text("made by sny")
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
            .navigationTitle("Settings")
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
                                    Text("Active")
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

                        Text("Add Another Mosque")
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
                            Text("No Mosque Selected")
                                .font(.system(size: 16, weight: .regular))
                                .foregroundStyle(Theme.Colors.textPrimary)

                            Text("Tap to connect")
                                .font(.system(size: 12, weight: .regular))
                                .foregroundStyle(Theme.Colors.textTertiary)
                        }
                    }
                }
            }
        } header: {
            HStack {
                Text("Mosque")
                if prayerViewModel.hasSelectedMosque {
                    Spacer()
                    Text("Powered by Mawaqit")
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
                    title: "Prayer Notifications",
                    subtitle: "Adhan & iqama alerts"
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
                    title: "Muezzin"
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
                        title: viewModel.isAdhanPreviewPlaying ? "Stop Preview" : "Preview Adhan"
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
                    title: "Fajr Adhan"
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
                        title: viewModel.isFajrPreviewPlaying ? "Stop Preview" : "Preview Fajr Adhan"
                    )
                }
            }
        } header: {
            Text("Prayer Notifications")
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
                    title: "Auto-Accumulation",
                    subtitle: "Auto-add missed prayers to Qada"
                )
            }
            .tint(Theme.Colors.primary)
        } header: {
            Text("Qada Tracker")
        }
    }

    private var appearanceSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                SettingsRowView(
                    icon: "paintpalette.fill",
                    color: Theme.Colors.primary,
                    title: "Theme Color"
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
                    title: "Force Dark Mode",
                    subtitle: "Always use dark theme"
                )
            }
            .tint(Theme.Colors.primary)
        } header: {
            Text("Appearance")
        }
    }

    private var supportSection: some View {
        Section {
            Button { viewModel.openMailApp() } label: {
                HStack {
                    SettingsRowView(
                        icon: "envelope.fill",
                        color: .blue,
                        title: "Contact Support"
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
                        title: "Rate Hudarine"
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
                        title: "Privacy Policy"
                    )
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }
        } header: {
            Text("Support & Community")
        }
    }

    private var creditsSection: some View {
        Section {
            creditRow(title: "Prayer Times", detail: "Mawaqit", icon: "clock.fill", color: Theme.Colors.primary)
            creditRow(title: "Asma Al-Husna Audio", detail: "ElevenLabs", icon: "waveform", color: .pink)
            creditRow(title: "Quran Translation", detail: "Sahih International", icon: "book.fill", color: Theme.Colors.secondary)
            creditRow(title: "Islamic Calendar", detail: "AlAdhan API", icon: "calendar", color: .teal)
        } header: {
            Text("Credits & Acknowledgments")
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

    private var developerSection: some View {
        Section {
            NavigationLink(destination: LogoGeneratorView()) {
                SettingsRowView(
                    icon: "paintbrush.fill",
                    color: .cyan,
                    title: "App Icon Generator"
                )
            }
        } header: {
            Text("Developer Tools")
        }
    }
}

#Preview {
    SettingsView()
        .environment(PrayerTimesViewModel())
}
