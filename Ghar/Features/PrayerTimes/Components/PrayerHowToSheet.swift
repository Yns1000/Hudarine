import SwiftUI

struct PrayerHowToItem: Identifiable, Hashable {
    let key: String
    let arabic: String
    let icon: String
    let rakat: Int

    var id: String { key }

    var localizedName: String {
        String(localized: String.LocalizationValue(key), bundle: LanguageManager.bundle)
    }

    static let all: [PrayerHowToItem] = [
        PrayerHowToItem(key: "Fajr", arabic: "الفجر", icon: "sunrise.fill", rakat: 2),
        PrayerHowToItem(key: "Dhuhr", arabic: "الظهر", icon: "sun.max.fill", rakat: 4),
        PrayerHowToItem(key: "Asr", arabic: "العصر", icon: "sun.min.fill", rakat: 4),
        PrayerHowToItem(key: "Maghrib", arabic: "المغرب", icon: "sunset.fill", rakat: 3),
        PrayerHowToItem(key: "Isha", arabic: "العشاء", icon: "moon.stars.fill", rakat: 4)
    ]
}

struct PrayerHowToSheet: View {
    let item: PrayerHowToItem

    private let deepGreen = Color(red: 0.05, green: 0.17, blue: 0.13)
    private let gold = Color(red: 0.87, green: 0.69, blue: 0.45)

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                header

                ScrollView(showsIndicators: false) {
                    VStack(spacing: Theme.Spacing.md) {
                        rakatPath
                            .padding(.top, Theme.Spacing.lg)

                        ruleCard

                        wordsCard
                    }
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.bottom, Theme.Spacing.lg)
                }

                if let guide = PracticalGuidesStore.loadAll().first(where: { $0.id == "salat" }) {
                    NavigationLink {
                        GuidePlayerView(guide: guide, inSheet: true)
                    } label: {
                        HStack(spacing: 8) {
                            Image("ruku")
                                .resizable()
                                .renderingMode(.template)
                                .scaledToFit()
                                .frame(width: 20, height: 20)
                            Text("The step by step guide, with its sources", bundle: LanguageManager.bundle)
                                .font(.system(size: 15, weight: .semibold, design: .rounded))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(RoundedRectangle(cornerRadius: Theme.Radius.md).fill(Theme.Colors.primary))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, Theme.Spacing.md)
                    .padding(.bottom, Theme.Spacing.lg)
                }
            }
            .background(Theme.Colors.background)
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private var header: some View {
        HStack(spacing: Theme.Spacing.md) {
            Image(systemName: item.icon)
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(gold)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.localizedName)
                    .font(.system(size: 26, weight: .bold, design: .serif))
                    .foregroundStyle(.white)
                Text(item.arabic)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white.opacity(0.7))
            }

            Spacer()

            Text(String(format: String(localized: "%lld rak'at", bundle: LanguageManager.bundle), item.rakat))
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(deepGreen)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Capsule().fill(gold))
        }
        .padding(.horizontal, Theme.Spacing.lg)
        .padding(.top, Theme.Spacing.xl)
        .padding(.bottom, Theme.Spacing.lg)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(colors: [deepGreen, deepGreen.opacity(0.92)], startPoint: .top, endPoint: .bottom)
        )
    }

    private var rakatPath: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("The path", bundle: LanguageManager.bundle)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textSecondary)
                .textCase(.uppercase)

            ZStack(alignment: .top) {
                Rectangle()
                    .fill(Theme.Colors.primary.opacity(0.18))
                    .frame(height: 2)
                    .padding(.top, 21)
                    .padding(.horizontal, 44)

                HStack(spacing: 0) {
                    ForEach(1...item.rakat, id: \.self) { unit in
                        VStack(spacing: 6) {
                            Text("\(unit)")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(Circle().fill(Theme.Colors.primary))
                                .overlay(
                                    Circle().strokeBorder(gold, lineWidth: sits(after: unit) ? 2.5 : 0)
                                )

                            Text(sitLabel(after: unit))
                                .font(.system(size: 9, weight: .semibold, design: .rounded))
                                .foregroundStyle(gold)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .padding(Theme.Spacing.md)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.lg).fill(Theme.Colors.surface))
    }

    private func sits(after unit: Int) -> Bool {
        unit == item.rakat || (item.rakat > 2 && unit == 2)
    }

    private func sitLabel(after unit: Int) -> String {
        if unit == item.rakat {
            return String(localized: "Tashahhud + salam", bundle: LanguageManager.bundle)
        }
        if item.rakat > 2 && unit == 2 {
            return String(localized: "1st tashahhud", bundle: LanguageManager.bundle)
        }
        return " "
    }

    private var ruleCard: some View {
        HStack(alignment: .center, spacing: Theme.Spacing.sm) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 16))
                .foregroundStyle(gold)

            Text(item.rakat == 2
                 ? String(localized: "One sitting at the end: the tashahhud, the prayer upon the Prophet ﷺ, then the salam.", bundle: LanguageManager.bundle)
                 : String(localized: "First tashahhud after the 2nd unit. At the end, the tashahhud again with the prayer upon the Prophet ﷺ, then the salam.", bundle: LanguageManager.bundle))
                .font(Theme.Typography.callout)
                .foregroundStyle(Theme.Colors.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(Theme.Spacing.md)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.lg).fill(gold.opacity(0.1)))
    }

    private var wordsCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            Text("In each unit", bundle: LanguageManager.bundle)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textSecondary)
                .textCase(.uppercase)

            VStack(spacing: 0) {
                wordRow(icon: "figure.stand",
                        position: String(localized: "Standing", bundle: LanguageManager.bundle),
                        words: String(localized: "Al-Faatiha, then a short surah", bundle: LanguageManager.bundle))
                Divider().padding(.leading, 52)
                wordRow(icon: nil, custom: "ruku",
                        position: String(localized: "Bowing", bundle: LanguageManager.bundle),
                        words: "3 × Subhana Rabbiya al-'Adhim")
                Divider().padding(.leading, 52)
                wordRow(icon: "arrow.up",
                        position: String(localized: "Rising", bundle: LanguageManager.bundle),
                        words: "Sami'Allahu liman hamidah, Rabbana wa laka al-hamd")
                Divider().padding(.leading, 52)
                wordRow(icon: nil, custom: "salah",
                        position: String(localized: "Prostrating, twice", bundle: LanguageManager.bundle),
                        words: "3 × Subhana Rabbiya al-A'la")
            }
            .background(RoundedRectangle(cornerRadius: Theme.Radius.lg).fill(Theme.Colors.surface))
        }
    }

    private func wordRow(icon: String?, custom: String? = nil, position: String, words: String) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Group {
                if let custom {
                    Image(custom)
                        .resizable()
                        .renderingMode(.template)
                        .scaledToFit()
                        .frame(width: 18, height: 18)
                } else if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                }
            }
            .foregroundStyle(Theme.Colors.primary)
            .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: 1) {
                Text(position)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textSecondary)
                Text(words)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 10)
    }
}
