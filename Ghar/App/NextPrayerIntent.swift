import AppIntents
import Foundation

struct NextPrayerIntent: AppIntent {
    static var title: LocalizedStringResource = "Next Prayer"
    static var description = IntentDescription("Tells you the next prayer time at your mosque.")
    static var openAppWhenRun: Bool = false

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let data = UserDefaults(suiteName: AppConstants.appGroupSuiteName)?
                .data(forKey: AppConstants.Keys.savedMosquesData),
              let mosques = try? JSONDecoder().decode([SavedMosque].self, from: data),
              !mosques.isEmpty else {
            return .result(dialog: IntentDialog(stringLiteral:
                String(localized: "No mosque is set up yet. Open Ghar to add one.", bundle: LanguageManager.bundle)))
        }

        let index = UserDefaults(suiteName: AppConstants.appGroupSuiteName)?
            .integer(forKey: AppConstants.Keys.currentMosqueIndex) ?? 0
        let mosque = index >= 0 && index < mosques.count ? mosques[index] : mosques[0]

        let store = PrayerCalendarStore.shared
        let now = Date()
        var upcoming: (name: String, time: Date)?

        if let today = store.prayerDates(on: now, slug: mosque.slug) {
            upcoming = today.first(where: { $0.time > now && $0.name != "Sunrise" })
        }
        if upcoming == nil,
           let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: now),
           let tomorrowPrayers = store.prayerDates(on: tomorrow, slug: mosque.slug) {
            upcoming = tomorrowPrayers.first(where: { $0.name != "Sunrise" })
        }

        guard let prayer = upcoming else {
            return .result(dialog: IntentDialog(stringLiteral:
                String(localized: "Prayer times are not available right now. Open Ghar to refresh them.", bundle: LanguageManager.bundle)))
        }

        let localizedName = String(localized: String.LocalizationValue(prayer.name), bundle: LanguageManager.bundle)

        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm"
        let timeString = timeFormatter.string(from: prayer.time)

        let remaining = prayer.time.timeIntervalSince(now)
        let hours = Int(remaining) / 3600
        let minutes = (Int(remaining) % 3600) / 60
        let remainingString: String
        if hours > 0 {
            remainingString = String(
                format: String(localized: "in %1$d h %2$d min", bundle: LanguageManager.bundle),
                hours, minutes
            )
        } else {
            remainingString = String(
                format: String(localized: "in %d min", bundle: LanguageManager.bundle),
                max(1, minutes)
            )
        }

        let mosqueName = MosqueTranslationService.nameIsArabic(mosque.name)
            ? MosqueTranslationService.translateArabicName(mosque.name)
            : mosque.name

        let sentence = String(
            format: String(localized: "%1$@ is at %2$@, %3$@, at %4$@.", bundle: LanguageManager.bundle),
            localizedName, timeString, remainingString, mosqueName
        )

        return .result(dialog: IntentDialog(stringLiteral: sentence))
    }
}

struct GharShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: NextPrayerIntent(),
            phrases: [
                "Next prayer in \(.applicationName)",
                "When is the next prayer in \(.applicationName)",
                "Prochaine prière dans \(.applicationName)",
                "C'est quand la prochaine prière dans \(.applicationName)",
                "الصلاة القادمة في \(.applicationName)"
            ],
            shortTitle: "Next Prayer",
            systemImageName: "moon.stars.fill"
        )
    }
}
