import SwiftUI

struct AboutGharSheet: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "v\(version) (\(build))"
    }

    private let features: [(icon: String, color: Color, title: String, desc: String)] = [
        ("clock.fill", Theme.Colors.primary, "Prayer Times", "Live athan & iqama from your mosque via Mawaqit, with multi-mosque support and countdown."),
        ("book.fill", Theme.Colors.secondary, "Quran", "Read with tajweed colors, listen to 100+ reciters, 50+ translations, and track your khatam."),
        ("location.north.fill", Theme.Colors.accentWarm, "Qibla", "Accurate compass with degree precision to find the direction of the Ka'bah."),
        ("checkmark.seal.fill", Theme.Colors.primary, "Sunnah Tracker", "Build daily Islamic habits with categories like Morning, Dhikr, Prayer, and Night routines."),
        ("clock.arrow.circlepath", Theme.Colors.accentWarm, "Qada Tracker", "Track missed prayers with auto-accumulation that adds them as each prayer time passes."),
        ("moon.stars.fill", Theme.Colors.secondary, "Fasting", "Track Ramadan and missed fasts, schedule make-up days, with monthly reminders."),
        ("banknote.fill", Theme.Colors.success, "Zakat & Sadaqah", "Calculate Zakat Al-Mal with live gold/silver prices, Zakat Al-Fitr, and verified charities."),
        ("calendar.badge.checkmark", Theme.Colors.accentWarm, "Hijri Calendar", "Islamic calendar with special days, events, and notifications."),
        ("list.star", Theme.Colors.accentWarm, "Asma Al-Husna", "Learn the 99 Names of Allah with meanings and memorization tracker."),
        ("circle.dotted.circle", Theme.Colors.primary, "Tasbih", "Digital dhikr counter for your daily remembrance.")
    ]

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Spacing.xl) {
                    heroSection

                    VStack(spacing: 0) {
                        ForEach(Array(features.enumerated()), id: \.offset) { idx, feature in
                            featureRow(
                                icon: feature.icon,
                                color: feature.color,
                                title: feature.title,
                                desc: feature.desc
                            )

                            if idx < features.count - 1 {
                                Rectangle()
                                    .fill(Theme.Colors.divider)
                                    .frame(height: 0.5)
                                    .padding(.leading, 56)
                            }
                        }
                    }
                    .glassCard(radius: Theme.Radius.lg, padding: 0)

                    valuesSection

                    VStack(spacing: 6) {
                        HStack(spacing: 4) {
                            Text("Made with", bundle: LanguageManager.bundle)
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(Theme.Colors.textTertiary)
                            Image(systemName: "heart.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(Theme.Colors.accentWarm)
                        }

                        Text(appVersion)
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundStyle(Theme.Colors.textTertiary.opacity(0.5))
                    }
                    .padding(.bottom, Theme.Spacing.xxl)
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.top, Theme.Spacing.md)
            }
            .background(Theme.Colors.background)
            .navigationTitle(String(localized: "About", bundle: LanguageManager.bundle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "Done", bundle: LanguageManager.bundle)) { dismiss() }
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.Colors.primary)
                }
            }
        }
    }

    private var heroSection: some View {
        VStack(spacing: Theme.Spacing.lg) {
            GharIconView(style: .tinted, customColor: colorScheme == .dark ? .white : Theme.Colors.primary)
                .frame(width: 80, height: 80)

            VStack(spacing: 8) {
                Text("Ghar")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("Prayer, Quran, Qibla and your daily acts of worship.", bundle: LanguageManager.bundle)
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, Theme.Spacing.lg)
    }

    private var valuesSection: some View {
        VStack(spacing: 0) {
            valueRow(
                icon: "hand.raised.fill",
                color: Theme.Colors.primary,
                title: "Privacy First",
                desc: "All your data stays on your device. No account needed, no tracking, no ads."
            )

            Rectangle()
                .fill(Theme.Colors.divider)
                .frame(height: 0.5)
                .padding(.leading, 56)

            valueRow(
                icon: "wifi.slash",
                color: Theme.Colors.secondary,
                title: "Offline Ready",
                desc: "Core features work without internet. Prayer times, Quran, Qibla, all offline."
            )

            Rectangle()
                .fill(Theme.Colors.divider)
                .frame(height: 0.5)
                .padding(.leading, 56)

            valueRow(
                icon: "arrow.triangle.2.circlepath",
                color: Theme.Colors.accentWarm,
                title: "Always Improving",
                desc: "Regular updates with new features, fixes, and improvements based on your feedback."
            )
        }
        .glassCard(radius: Theme.Radius.lg, padding: 0)
    }

    private func valueRow(icon: String, color: Color, title: String, desc: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 32, height: 32)
                .background(
                    Circle()
                        .fill(color.opacity(0.12))
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(String(localized: String.LocalizationValue(title), bundle: LanguageManager.bundle))
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text(String(localized: String.LocalizationValue(desc), bundle: LanguageManager.bundle))
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 10)
    }

    private func featureRow(icon: String, color: Color, title: String, desc: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 32, height: 32)
                .background(
                    Circle()
                        .fill(color.opacity(0.12))
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(String(localized: String.LocalizationValue(title), bundle: LanguageManager.bundle))
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text(String(localized: String.LocalizationValue(desc), bundle: LanguageManager.bundle))
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 10)
    }
}
