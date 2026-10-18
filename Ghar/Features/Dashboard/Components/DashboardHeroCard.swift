import SwiftUI

struct DashboardHeroCard: View {
    let prayerViewModel: PrayerTimesViewModel
    let todayEvent: String?
    let onOpenPrayer: () -> Void

    var body: some View {
        Group {
            if let current = prayerViewModel.currentPrayer {
                Button(action: onOpenPrayer) {
                    currentPrayerHero(current: current)
                }
                .buttonStyle(.plain)
            } else if let next = prayerViewModel.nextPrayer {
                Button(action: onOpenPrayer) {
                    liveHeroCard(next: next)
                }
                .buttonStyle(.plain)
            } else if prayerViewModel.errorMessage != nil && prayerViewModel.prayers.isEmpty && prayerViewModel.hasSelectedMosque {
                errorHero
            } else if prayerViewModel.hasSelectedMosque && !prayerViewModel.prayers.isEmpty {
                Button(action: onOpenPrayer) {
                    allDoneHero
                }
                .buttonStyle(.plain)
            } else {
                Button(action: onOpenPrayer) {
                    setupHero
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var isUrgent: Bool {
        prayerViewModel.countdownSeconds > 0 && prayerViewModel.countdownSeconds < 900
    }

    private var isRamadan: Bool {
        Calendar(identifier: .islamicUmmAlQura).component(.month, from: HijriDateHelper.adjusted()) == 9
    }

    private func isIftar(_ prayer: PrayerEntry) -> Bool {
        isRamadan && prayer.name == .maghrib
    }

    private var heroPills: some View {
        HStack(spacing: 8) {
            if let event = todayEvent {
                eventPill(event)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var showPills: Bool {
        todayEvent != nil
    }

    private func currentPrayerHero(current: PrayerEntry) -> some View {
        VStack(spacing: Theme.Spacing.md) {
            HStack(alignment: .center) {
                HStack(spacing: 8) {
                    Image(systemName: isIftar(current) ? "fork.knife" : current.name.icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(current.name.heroInk.opacity(0.9))
                    Text(isIftar(current)
                        ? String(localized: "Iftar", bundle: LanguageManager.bundle)
                        : current.name.localizedName)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(current.name.heroInk)
                }

                Spacer()

                Text("Now", bundle: LanguageManager.bundle)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(current.name.heroInk.opacity(0.62))
            }

            VStack(spacing: 5) {
                Text(current.formattedTime)
                    .font(.system(size: 46, weight: .bold, design: .serif))
                    .foregroundStyle(current.name.heroInk)

                if let iqama = current.formattedIqamaTime {
                    Text("\(String(localized: "Iqama", bundle: LanguageManager.bundle)) \(iqama)")
                        .font(.system(size: 17, weight: .bold, design: .monospaced))
                        .foregroundStyle(current.name.heroAccent)
                }
            }
            .frame(maxWidth: .infinity, alignment: .center)

            Text(prayerViewModel.displayMosqueName)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(current.name.heroInk.opacity(0.65))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .center)

            if isIftar(current) {
                iftarDua
            }

            if showPills {
                heroPills
            }
        }
        .padding(Theme.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                LinearGradient(
                    colors: current.name.gradientColors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Circle()
                    .fill(Theme.Colors.accent)
                    .frame(width: 150, height: 150)
                    .blur(radius: 40)
                    .offset(x: 100, y: 50)
                    .opacity(0.4)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous))
        .shadow(color: Theme.Colors.primary.opacity(0.4), radius: 25, x: 0, y: 15)
    }

    private func liveHeroCard(next: PrayerEntry) -> some View {
        VStack(spacing: Theme.Spacing.md) {
            HStack(alignment: .center) {
                HStack(spacing: 8) {
                    Image(systemName: isIftar(next) ? "fork.knife" : next.name.icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(next.name.heroInk.opacity(0.9))
                    Text(isIftar(next)
                        ? String(localized: "Iftar", bundle: LanguageManager.bundle)
                        : next.name.localizedName)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(next.name.heroInk)
                }

                Spacer()

                if let iqama = next.formattedIqamaTime {
                    Text("\(String(localized: "Iqama", bundle: LanguageManager.bundle)) \(iqama)")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(next.name.heroInk.opacity(0.62))
                }
            }

            VStack(spacing: 5) {
                Text(next.formattedTime)
                    .font(.system(size: 46, weight: .bold, design: .serif))
                    .foregroundStyle(next.name.heroInk)

                Text(prayerViewModel.formattedCountdown)
                    .font(.system(size: 17, weight: .bold, design: .monospaced))
                    .foregroundStyle(next.name.heroAccent)
                    .contentTransition(.numericText())
                    .animation(.linear(duration: 0.3), value: prayerViewModel.formattedCountdown)
            }
            .frame(maxWidth: .infinity, alignment: .center)

            Text(prayerViewModel.displayMosqueName)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(next.name.heroInk.opacity(0.65))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .center)

            if showPills {
                heroPills
            }
        }
        .padding(Theme.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                LinearGradient(
                    colors: next.name.gradientColors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Circle()
                    .fill(Theme.Colors.accent)
                    .frame(width: 150, height: 150)
                    .blur(radius: 40)
                    .offset(x: 100, y: 50)
                    .opacity(0.4)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous))
        .shadow(color: Theme.Colors.primary.opacity(0.4), radius: 25, x: 0, y: 15)
    }

    private var errorHero: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack {
                Image(systemName: "wifi.exclamationmark")
                    .foregroundStyle(Theme.Colors.warning)
                Text("Connection issue", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.subheadline.weight(.medium))
                    .foregroundStyle(Color.white.opacity(0.9))
                Spacer()
            }

            Text("Times unavailable", bundle: LanguageManager.bundle)
                .font(.system(size: 28, weight: .bold, design: .serif))
                .foregroundStyle(Color.white)

            Text("Check your connection, then try again.", bundle: LanguageManager.bundle)
                .font(Theme.Typography.callout)
                .foregroundStyle(Color.white.opacity(0.7))

            Button {
                prayerViewModel.loadPrayerTimes()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12, weight: .bold))
                    Text("Retry", bundle: LanguageManager.bundle)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                }
                .foregroundStyle(Theme.Colors.primaryDark)
                .padding(.horizontal, 18)
                .padding(.vertical, 9)
                .background(Color.white)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(Theme.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                Theme.Colors.primaryDark
                LinearGradient(
                    colors: [Theme.Colors.primary.opacity(0.6), Theme.Colors.primaryDark.opacity(0.3)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous))
        .shadow(color: Theme.Colors.primary.opacity(0.3), radius: 25, x: 0, y: 15)
    }

    private var allDoneHero: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Theme.Colors.secondary)
                Text("All Prayers Done", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.subheadline.weight(.medium))
                    .foregroundStyle(Color.white.opacity(0.9))
                Spacer()
            }

            Text("Masha'Allah", bundle: LanguageManager.bundle)
                .font(.system(size: 34, weight: .bold, design: .serif))
                .foregroundStyle(Color.white)

            Text("See you tomorrow, in sha Allah", bundle: LanguageManager.bundle)
                .font(Theme.Typography.callout)
                .foregroundStyle(Color.white.opacity(0.7))

            if showPills {
                heroPills
            }
        }
        .padding(Theme.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                Theme.Colors.primaryDark
                LinearGradient(
                    colors: [Theme.Colors.primary.opacity(0.8), Theme.Colors.primaryDark.opacity(0.2)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous))
        .shadow(color: Theme.Colors.primary.opacity(0.4), radius: 25, x: 0, y: 15)
    }

    private var setupHero: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack {
                Image(systemName: "moon.stars.fill")
                    .foregroundStyle(Theme.Colors.secondary)
                Text("Prayer Times", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.subheadline.weight(.medium))
                    .foregroundStyle(Color.white.opacity(0.9))
                Spacer()
            }

            Text("Connect a Mosque", bundle: LanguageManager.bundle)
                .font(.system(size: 28, weight: .bold, design: .serif))
                .foregroundStyle(Color.white)

            Text("Tap here to set up your mosque and see live prayer times", bundle: LanguageManager.bundle)
                .font(Theme.Typography.callout)
                .foregroundStyle(Color.white.opacity(0.7))
        }
        .padding(Theme.Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                Theme.Colors.primaryDark
                LinearGradient(
                    colors: [Theme.Colors.primary.opacity(0.8), Theme.Colors.primaryDark.opacity(0.2)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Circle()
                    .fill(Theme.Colors.accent)
                    .frame(width: 150, height: 150)
                    .blur(radius: 40)
                    .offset(x: 100, y: 50)
                    .opacity(0.6)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous))
        .shadow(color: Theme.Colors.primary.opacity(0.4), radius: 25, x: 0, y: 15)
    }

    private var iftarDua: some View {
        VStack(alignment: .trailing, spacing: 6) {
            Text("ذَهَبَ الظَّمَأُ وَابْتَلَّتِ الْعُرُوقُ وَثَبَتَ الْأَجْرُ إِنْ شَاءَ اللَّهُ")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.white)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .environment(\.layoutDirection, .rightToLeft)

            Text("Dua for breaking the fast", bundle: LanguageManager.bundle)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.6))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(Color.white.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
    }

    private func eventPill(_ name: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "star.fill")
                .font(.system(size: 9))
                .foregroundStyle(Theme.Colors.accentWarm)

            Text(String(localized: String.LocalizationValue(name), bundle: LanguageManager.bundle))
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Color.white.opacity(0.15))
        .clipShape(Capsule())
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
