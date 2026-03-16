import SwiftUI
import AVFoundation

struct PrayerNotificationSheet: View {
    @Environment(PrayerTimesViewModel.self) private var viewModel
    @Environment(\.dismiss) private var dismiss
    @State private var audioPlayer: AVAudioPlayer?
    @State private var playingSound: String?
    @State private var expandedPrayer: PrayerName?

    private let salatPrayers: [PrayerName] = [.fajr, .dhuhr, .asr, .maghrib, .isha]

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.Colors.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: Theme.Spacing.xl) {
                        muezzinCard
                        prayerCards
                    }
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.top, Theme.Spacing.sm)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("Notifications")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.primary)
                }
            }
        }
        .onDisappear { stopPreview() }
    }

    private var muezzinCard: some View {
        VStack(spacing: 0) {
            VStack(spacing: Theme.Spacing.md) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Theme.Colors.primary.opacity(0.15), Theme.Colors.secondary.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 56, height: 56)

                    Image(systemName: "speaker.wave.3.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(Theme.Colors.primary)
                }

                Text("Adhan Sound")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text(globalAdhan.displayName)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Spacing.lg)

            Divider().background(Theme.Colors.glassBorderFaint)

            HStack(spacing: Theme.Spacing.sm) {
                Menu {
                    ForEach(AdhanSound.allCases) { sound in
                        Button {
                            UserDefaults.standard.set(sound.rawValue, forKey: "selectedAdhanSound")
                            stopPreview()
                        } label: {
                            HStack {
                                Text(sound.displayName)
                                if globalAdhan == sound { Image(systemName: "checkmark") }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "music.note")
                            .font(.system(size: 12, weight: .semibold))
                        Text("Change Muezzin")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(Theme.Colors.primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Theme.Colors.primary.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                if globalAdhan.isCustom {
                    Button {
                        if playingSound == globalAdhan.rawValue {
                            stopPreview()
                        } else {
                            playPreview(globalAdhan.rawValue)
                        }
                    } label: {
                        Image(systemName: playingSound == globalAdhan.rawValue ? "stop.fill" : "play.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.Colors.accent)
                            .frame(width: 44, height: 44)
                            .background(Theme.Colors.accent.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)

            let fajrRaw = UserDefaults.standard.string(forKey: "selectedFajrAdhanSound") ?? FajrAdhanSound.sameAsRegular.rawValue
            let fajrSelection = FajrAdhanSound(rawValue: fajrRaw) ?? .sameAsRegular

            Divider().background(Theme.Colors.glassBorderFaint)

            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "moon.haze.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.Colors.secondary)

                Text("Fajr")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Spacer()

                Menu {
                    ForEach(FajrAdhanSound.allCases) { sound in
                        Button {
                            UserDefaults.standard.set(sound.rawValue, forKey: "selectedFajrAdhanSound")
                            stopPreview()
                        } label: {
                            HStack {
                                Text(sound.displayName)
                                if fajrSelection == sound { Image(systemName: "checkmark") }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(fajrSelection.displayName)
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Theme.Colors.surfaceSecondary)
                    .clipShape(Capsule())
                }

                if fajrSelection == .fajrSpecial {
                    Button {
                        if playingSound == "f1.mp3" {
                            stopPreview()
                        } else {
                            playPreview("f1.mp3")
                        }
                    } label: {
                        Image(systemName: playingSound == "f1.mp3" ? "stop.fill" : "play.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Theme.Colors.accent)
                            .frame(width: 28, height: 28)
                            .background(Theme.Colors.accent.opacity(0.1))
                            .clipShape(Circle())
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, 12)
        }
        .glassCard()
    }

    private var prayerCards: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("PER PRAYER")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.textTertiary)
                .padding(.leading, Theme.Spacing.sm)

            VStack(spacing: Theme.Spacing.sm) {
                ForEach(salatPrayers) { prayer in
                    prayerCard(prayer: prayer)
                }
            }
        }
    }

    private func prayerCard(prayer: PrayerName) -> some View {
        let isEnabled = viewModel.isNotificationEnabled(for: prayer)
        let perPrayerKey = "adhanSound_\(prayer.rawValue)"
        let hasCustom = UserDefaults.standard.string(forKey: perPrayerKey) != nil
        let customSound = UserDefaults.standard.string(forKey: perPrayerKey).flatMap { AdhanSound(rawValue: $0) }
        let isExpanded = expandedPrayer == prayer
        let color = prayer.gradientColors.first ?? Theme.Colors.primary

        return VStack(spacing: 0) {
            HStack(spacing: Theme.Spacing.md) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [color.opacity(0.2), color.opacity(0.08)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 40, height: 40)

                    Image(systemName: prayer.icon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(color)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(prayer.rawValue)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(isEnabled ? Theme.Colors.textPrimary : Theme.Colors.textTertiary)

                    HStack(spacing: 4) {
                        Image(systemName: hasCustom ? "music.note" : "waveform")
                            .font(.system(size: 9, weight: .bold))
                        Text(hasCustom ? (customSound?.displayName ?? "Custom") : "Default")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                    }
                    .foregroundStyle(Theme.Colors.textTertiary)
                }

                Spacer()

                Button {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        expandedPrayer = isExpanded ? nil : prayer
                    }
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(isExpanded ? Theme.Colors.primary : Theme.Colors.textTertiary)
                        .frame(width: 32, height: 32)
                        .background(isExpanded ? Theme.Colors.primary.opacity(0.1) : Theme.Colors.surfaceSecondary)
                        .clipShape(Circle())
                }

                Toggle("", isOn: Binding(
                    get: { isEnabled },
                    set: { _ in viewModel.toggleNotification(for: prayer) }
                ))
                .tint(color)
                .labelsHidden()
                .fixedSize()
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, 12)

            if isExpanded {
                Divider().background(Theme.Colors.glassBorderFaint)

                HStack(spacing: Theme.Spacing.sm) {
                    Text("Muezzin")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textSecondary)

                    Spacer()

                    Menu {
                        Button {
                            UserDefaults.standard.removeObject(forKey: perPrayerKey)
                        } label: {
                            HStack {
                                Text("Use Default")
                                if !hasCustom { Image(systemName: "checkmark") }
                            }
                        }

                        ForEach(AdhanSound.allCases.filter { $0 != .defaultSound }) { sound in
                            Button {
                                UserDefaults.standard.set(sound.rawValue, forKey: perPrayerKey)
                            } label: {
                                HStack {
                                    Text(sound.displayName)
                                    if customSound == sound { Image(systemName: "checkmark") }
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(hasCustom ? (customSound?.displayName ?? "Custom") : "Default")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 9, weight: .bold))
                        }
                        .foregroundStyle(Theme.Colors.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Theme.Colors.primary.opacity(0.08))
                        .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.vertical, 12)
            }
        }
        .glassCard()
        .opacity(isEnabled ? 1.0 : 0.5)
        .animation(.easeInOut(duration: 0.2), value: isEnabled)
    }

    private var globalAdhan: AdhanSound {
        let raw = UserDefaults.standard.string(forKey: "selectedAdhanSound") ?? AdhanSound.defaultSound.rawValue
        return AdhanSound(rawValue: raw) ?? .defaultSound
    }

    private func playPreview(_ fileName: String) {
        stopPreview()
        let name = fileName.replacingOccurrences(of: ".mp3", with: "")
        guard let url = Bundle.main.url(forResource: name, withExtension: "mp3") else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.play()
            playingSound = fileName
        } catch {
            playingSound = nil
        }
    }

    private func stopPreview() {
        audioPlayer?.stop()
        audioPlayer = nil
        playingSound = nil
    }
}
