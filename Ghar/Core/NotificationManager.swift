import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()

    private let defaults = AppGroup.shared
    private let maxHorizonDays = 14
    private let pendingBudget = 60
    private let dailySalat: [PrayerName] = [.fajr, .dhuhr, .asr, .maghrib, .isha]
    private init() {}

    var isAuthorized: Bool = false

    func requestAuthorization() async throws -> Bool {
        let center = UNUserNotificationCenter.current()
        let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
        self.isAuthorized = granted
        return granted
    }

    func cancelPrayerNotifications() {
        let center = UNUserNotificationCenter.current()
        center.getPendingNotificationRequests { requests in
            let prayerIdentifiers = requests
                .map { $0.identifier }
                .filter { $0.hasPrefix("prayer-") }
            center.removePendingNotificationRequests(withIdentifiers: prayerIdentifiers)
        }
    }

    func isNotificationEnabled(for prayerName: PrayerName) -> Bool {
        defaults.object(forKey: "notif_\(prayerName.rawValue)") as? Bool ?? true
    }

    func setNotificationEnabled(_ enabled: Bool, for prayerName: PrayerName) {
        defaults.set(enabled, forKey: "notif_\(prayerName.rawValue)")
    }

    var areWarningsEnabled: Bool {
        defaults.bool(forKey: AppConstants.Keys.prayerWarningsEnabled)
    }

    func setWarningsEnabled(_ enabled: Bool) {
        defaults.set(enabled, forKey: AppConstants.Keys.prayerWarningsEnabled)
    }

    var isJumuaReminderEnabled: Bool {
        defaults.bool(forKey: AppConstants.Keys.jumuaReminderEnabled)
    }

    func setJumuaReminderEnabled(_ enabled: Bool) {
        defaults.set(enabled, forKey: AppConstants.Keys.jumuaReminderEnabled)
    }

    var isLeaveReminderEnabled: Bool {
        defaults.bool(forKey: "leaveReminderEnabled")
    }

    func setLeaveReminderEnabled(_ enabled: Bool) {
        defaults.set(enabled, forKey: "leaveReminderEnabled")
        if !enabled {
            cancelLeaveReminder()
        }
    }

    func scheduleLeaveReminder(for travel: TravelInfo, mosqueName: String) {
        cancelLeaveReminder()
        guard isLeaveReminderEnabled,
              travel.leaveDate > Date().addingTimeInterval(30) else { return }

        let content = UNMutableNotificationContent()
        content.title = String(
            format: String(localized: "Time to leave for %@", bundle: LanguageManager.bundle),
            travel.prayerName
        )
        content.body = String(
            format: String(localized: "%d min to %@, leave now to arrive before the adhan.", bundle: LanguageManager.bundle),
            travel.etaMinutes, mosqueName
        )
        content.sound = .default
        content.interruptionLevel = .timeSensitive

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: travel.leaveDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "leave-reminder", content: content, trigger: trigger)
        )
    }

    func cancelLeaveReminder() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["leave-reminder"])
    }

    var isSuhoorAlertEnabled: Bool {
        defaults.object(forKey: "suhoorAlertEnabled") as? Bool ?? true
    }

    func setSuhoorAlertEnabled(_ enabled: Bool) {
        defaults.set(enabled, forKey: "suhoorAlertEnabled")
    }

    private func notificationSoundName(for mp3FileName: String) -> UNNotificationSoundName {
        UNNotificationSoundName(rawValue: "notif_" + mp3FileName.replacingOccurrences(of: ".mp3", with: ".caf"))
    }

    private func adhanSound(for prayerName: PrayerName) -> UNNotificationSound {
        let perPrayerKey = "adhanSound_\(prayerName.rawValue)"
        if let perPrayerRaw = UserDefaults.standard.string(forKey: perPrayerKey),
           let perPrayerSound = AdhanSound(rawValue: perPrayerRaw),
           perPrayerSound.isCustom {
            return UNNotificationSound(named: notificationSoundName(for: perPrayerSound.rawValue))
        }

        let fajrRaw = UserDefaults.standard.string(forKey: "selectedFajrAdhanSound") ?? FajrAdhanSound.sameAsRegular.rawValue
        let selectedFajr = FajrAdhanSound(rawValue: fajrRaw) ?? .sameAsRegular

        if prayerName == .fajr && selectedFajr == .fajrSpecial {
            return UNNotificationSound(named: notificationSoundName(for: "f1.mp3"))
        }

        let adhanRaw = UserDefaults.standard.string(forKey: "selectedAdhanSound") ?? AdhanSound.misharyAlafasy.rawValue
        let selectedAdhan = AdhanSound(rawValue: adhanRaw) ?? .misharyAlafasy

        guard selectedAdhan.isCustom else {
            return .default
        }

        return UNNotificationSound(named: notificationSoundName(for: selectedAdhan.rawValue))
    }

    func rescheduleAllPrayerNotifications(fallbackPrayers: [PrayerEntry] = [], fallbackMosqueName: String = "") async {
        let center = UNUserNotificationCenter.current()

        let pending = await center.pendingNotificationRequests()
        let prayerIdentifiers = pending.map(\.identifier).filter { $0.hasPrefix("prayer-") }
        center.removePendingNotificationRequests(withIdentifiers: prayerIdentifiers)

        guard defaults.bool(forKey: AppConstants.Keys.pushNotificationsEnabled) else { return }

        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }

        let enabledPrayers = dailySalat.filter { isNotificationEnabled(for: $0) }
        guard !enabledPrayers.isEmpty else { return }

        let hijriCalendar = Calendar(identifier: .islamicUmmAlQura)
        let hijriMonthNow = hijriCalendar.component(.month, from: HijriDateHelper.adjusted())
        let suhoorActive = isSuhoorAlertEnabled && (hijriMonthNow == 8 || hijriMonthNow == 9)

        let otherPendingCount = pending.count - prayerIdentifiers.count
        let perDay = enabledPrayers.count * (areWarningsEnabled ? 2 : 1) + (suhoorActive ? 1 : 0)
        let budget = max(0, pendingBudget - otherPendingCount)
        let horizonDays = min(maxHorizonDays, max(1, budget / perDay))

        guard let mosque = currentMosque(),
              let stored = PrayerCalendarStore.shared.load(slug: mosque.slug) else {
            scheduleFallbackNotifications(prayers: fallbackPrayers, mosqueName: fallbackMosqueName, center: center)
            return
        }

        let displayName = displayName(for: stored.mosqueName)
        let timeZone = TimeZone(identifier: stored.timezone ?? "") ?? .current
        var calendar = Calendar.current
        calendar.timeZone = timeZone

        let now = Date()
        let startOfToday = calendar.startOfDay(for: now)
        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "yyyyMMdd"
        dayFormatter.timeZone = timeZone

        for dayOffset in 0..<horizonDays {
            guard let day = calendar.date(byAdding: .day, value: dayOffset, to: startOfToday),
                  let dayTimes = PrayerCalendarStore.shared.times(on: day, slug: mosque.slug),
                  dayTimes.count >= 6 else { continue }

            let isFriday = calendar.component(.weekday, from: day) == 6
            let dayKey = dayFormatter.string(from: day)

            if isSuhoorAlertEnabled,
               hijriCalendar.component(.month, from: HijriDateHelper.adjusted(day)) == 9,
               let fajrMinutes = minutesOfDay(from: dayTimes[0]) {
                let imsakMinutes = fajrMinutes - max(0, stored.imsakNbMinBeforeFajr)
                let alertMinutes = imsakMinutes - 30
                if alertMinutes >= 0 {
                    var components = calendar.dateComponents([.year, .month, .day], from: day)
                    components.hour = alertMinutes / 60
                    components.minute = alertMinutes % 60
                    components.timeZone = timeZone

                    if let fireDate = calendar.date(from: components), fireDate > now {
                        let imsakString = String(format: "%02d:%02d", imsakMinutes / 60, imsakMinutes % 60)
                        let content = UNMutableNotificationContent()
                        content.title = String(localized: "Suhoor", bundle: LanguageManager.bundle)
                        content.body = String(
                            format: String(localized: "Suhoor ends at %@. Time to eat before Fajr.", bundle: LanguageManager.bundle),
                            imsakString
                        )
                        content.sound = .default
                        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                        try? await center.add(UNNotificationRequest(
                            identifier: "prayer-suhoor-\(mosque.slug)-\(dayKey)",
                            content: content,
                            trigger: trigger
                        ))
                    }
                }
            }

            if isFriday, isJumuaReminderEnabled,
               let jumuaString = stored.jumuaTime,
               let jumuaMinutes = minutesOfDay(from: jumuaString) {
                let reminderMinutes = jumuaMinutes - 45
                if reminderMinutes >= 0 {
                    var components = calendar.dateComponents([.year, .month, .day], from: day)
                    components.hour = reminderMinutes / 60
                    components.minute = reminderMinutes % 60
                    components.timeZone = timeZone

                    if let fireDate = calendar.date(from: components), fireDate > now {
                        let content = UNMutableNotificationContent()
                        content.title = String(localized: "Jumu'ah soon", bundle: LanguageManager.bundle)
                        content.body = String(
                            format: String(localized: "Jumu'ah at %@ is at %@. Prepare and head out early.", bundle: LanguageManager.bundle),
                            displayName, jumuaString
                        )
                        content.sound = .default
                        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                        try? await center.add(UNNotificationRequest(
                            identifier: "prayer-jumua-reminder-\(mosque.slug)-\(dayKey)",
                            content: content,
                            trigger: trigger
                        ))
                    }
                }
            }

            for (index, prayerName) in Self.calendarSlots {
                guard enabledPrayers.contains(prayerName) else { continue }

                let parts = dayTimes[index].split(separator: ":").compactMap { Int($0) }
                guard parts.count >= 2 else { continue }

                var components = calendar.dateComponents([.year, .month, .day], from: day)
                components.hour = parts[0]
                components.minute = parts[1]
                components.timeZone = timeZone

                guard let fireDate = calendar.date(from: components), fireDate > now else { continue }

                let effectiveName: PrayerName = (isFriday && prayerName == .dhuhr) ? .jumua : prayerName
                addPrayerRequest(
                    center: center,
                    identifier: "prayer-\(mosque.slug)-\(dayKey)-\(prayerName.rawValue)",
                    prayerName: effectiveName,
                    soundName: prayerName,
                    mosqueName: displayName,
                    components: components
                )

                if areWarningsEnabled {
                    let warningDate = fireDate.addingTimeInterval(-5 * 60)
                    guard warningDate > now else { continue }
                    var warningComponents = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: warningDate)
                    warningComponents.timeZone = timeZone
                    addWarningRequest(
                        center: center,
                        identifier: "prayer-warning-\(mosque.slug)-\(dayKey)-\(prayerName.rawValue)",
                        prayerName: effectiveName,
                        mosqueName: displayName,
                        components: warningComponents
                    )
                }
            }
        }
    }

    private static let calendarSlots: [(Int, PrayerName)] = [
        (0, .fajr), (2, .dhuhr), (3, .asr), (4, .maghrib), (5, .isha)
    ]

    private func currentMosque() -> SavedMosque? {
        guard let data = defaults.data(forKey: AppConstants.Keys.savedMosquesData),
              let mosques = try? JSONDecoder().decode([SavedMosque].self, from: data),
              !mosques.isEmpty else { return nil }
        let index = defaults.integer(forKey: AppConstants.Keys.currentMosqueIndex)
        guard index >= 0, index < mosques.count else { return mosques.first }
        return mosques[index]
    }

    private func displayName(for name: String) -> String {
        guard MosqueTranslationService.nameIsArabic(name) else { return name }
        return MosqueTranslationService.translateArabicName(name)
    }

    private func scheduleFallbackNotifications(prayers: [PrayerEntry], mosqueName: String, center: UNUserNotificationCenter) {
        let calendar = Calendar.current
        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "yyyyMMdd"

        for prayer in prayers {
            guard !prayer.isPassed,
                  prayer.name.isSalat,
                  prayer.name != .jumua,
                  isNotificationEnabled(for: prayer.name) else { continue }

            let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: prayer.time)
            let dayKey = dayFormatter.string(from: prayer.time)

            addPrayerRequest(
                center: center,
                identifier: "prayer-fallback-\(dayKey)-\(prayer.name.rawValue)",
                prayerName: prayer.name,
                soundName: prayer.name,
                mosqueName: mosqueName,
                components: components
            )

            if areWarningsEnabled {
                let warningDate = prayer.time.addingTimeInterval(-5 * 60)
                guard warningDate > Date() else { continue }
                let warningComponents = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: warningDate)
                addWarningRequest(
                    center: center,
                    identifier: "prayer-warning-fallback-\(dayKey)-\(prayer.name.rawValue)",
                    prayerName: prayer.name,
                    mosqueName: mosqueName,
                    components: warningComponents
                )
            }
        }
    }

    private func addPrayerRequest(
        center: UNUserNotificationCenter,
        identifier: String,
        prayerName: PrayerName,
        soundName: PrayerName,
        mosqueName: String,
        components: DateComponents
    ) {
        let content = UNMutableNotificationContent()
        content.title = String(
            format: String(localized: "Time for %@", bundle: LanguageManager.bundle),
            prayerName.localizedName
        )
        content.body = String(
            format: String(localized: "It is time for %@ prayer at %@.", bundle: LanguageManager.bundle),
            prayerName.localizedName, mosqueName
        )
        content.sound = adhanSound(for: soundName)

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
    }

    private func addWarningRequest(
        center: UNUserNotificationCenter,
        identifier: String,
        prayerName: PrayerName,
        mosqueName: String,
        components: DateComponents
    ) {
        let content = UNMutableNotificationContent()
        content.title = String(
            format: String(localized: "%@ in 5 minutes", bundle: LanguageManager.bundle),
            prayerName.localizedName
        )
        content.body = String(
            format: String(localized: "%@ at %@ in 5 minutes.", bundle: LanguageManager.bundle),
            prayerName.localizedName, mosqueName
        )
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        center.add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
    }

    func scheduleAdhkarReminders() {
        cancelAdhkarReminders()

        var morningComponents = DateComponents(hour: 8, minute: 0)
        var eveningComponents = DateComponents(hour: 18, minute: 0)

        if let mosque = currentMosque(),
           let dayTimes = PrayerCalendarStore.shared.times(on: Date(), slug: mosque.slug),
           dayTimes.count >= 6 {
            if let fajr = minutesOfDay(from: dayTimes[0]) {
                let target = fajr + 30
                morningComponents = DateComponents(hour: target / 60 % 24, minute: target % 60)
            }
            if let asr = minutesOfDay(from: dayTimes[3]) {
                let target = asr + 30
                eveningComponents = DateComponents(hour: target / 60 % 24, minute: target % 60)
            }
        }

        let center = UNUserNotificationCenter.current()

        let morningContent = UNMutableNotificationContent()
        morningContent.title = String(localized: "Morning Adhkar", bundle: LanguageManager.bundle)
        morningContent.body = String(localized: "Start your day with the remembrance of Allah.", bundle: LanguageManager.bundle)
        morningContent.sound = .default
        center.add(UNNotificationRequest(
            identifier: "adhkar-morning",
            content: morningContent,
            trigger: UNCalendarNotificationTrigger(dateMatching: morningComponents, repeats: true)
        ))

        let eveningContent = UNMutableNotificationContent()
        eveningContent.title = String(localized: "Evening Adhkar", bundle: LanguageManager.bundle)
        eveningContent.body = String(localized: "End your day with the remembrance of Allah.", bundle: LanguageManager.bundle)
        eveningContent.sound = .default
        center.add(UNNotificationRequest(
            identifier: "adhkar-evening",
            content: eveningContent,
            trigger: UNCalendarNotificationTrigger(dateMatching: eveningComponents, repeats: true)
        ))
    }

    func cancelAdhkarReminders() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: ["adhkar-morning", "adhkar-evening"])
    }

    private func minutesOfDay(from timeString: String) -> Int? {
        let parts = timeString.split(separator: ":").compactMap { Int($0) }
        guard parts.count >= 2 else { return nil }
        return parts[0] * 60 + parts[1]
    }

    func scheduleReminder(for habit: SunnahHabit) {
        guard isAuthorized, habit.reminderEnabled else { return }

        let center = UNUserNotificationCenter.current()
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Sunnah Reminder", bundle: LanguageManager.bundle)
        content.body = "\(String(localized: "Time to complete:", bundle: LanguageManager.bundle)) \(habit.titleEn)"
        content.sound = .default

        var dateComponents = DateComponents()
        if habit.frequency == .daily {
            dateComponents.hour = habit.reminderHour
            dateComponents.minute = habit.reminderMinute
        } else if habit.frequency == .weekly {
            dateComponents.weekday = habit.weekDay
            dateComponents.hour = habit.reminderHour
            dateComponents.minute = habit.reminderMinute
        } else {
            return
        }

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let identifier = "sunnah-\(habit.notificationIdentifier)"
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        center.add(request)
    }

    func cancelReminder(for habit: SunnahHabit) {
        let identifier = "sunnah-\(habit.notificationIdentifier)"
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }

    func updateReminder(for habit: SunnahHabit) {
        cancelReminder(for: habit)
        if habit.reminderEnabled {
            scheduleReminder(for: habit)
        }
    }

    func scheduleFastingReminders(daysRemaining: Int) {
        cancelFastingReminders()
        guard daysRemaining > 0 else { return }

        let center = UNUserNotificationCenter.current()
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Fasting days to make up", bundle: LanguageManager.bundle)
        content.body = String(format: String(localized: "You have %d days to make up before next Ramadan.", bundle: LanguageManager.bundle), daysRemaining)
        content.sound = .default

        var dateComponents = DateComponents()
        dateComponents.day = 1
        dateComponents.hour = 9
        dateComponents.minute = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: "fasting-monthly", content: content, trigger: trigger)
        center.add(request)
    }

    func cancelFastingReminders() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["fasting-monthly"])
    }

    func scheduleFastingEveNotification(for date: Date) {
        let center = UNUserNotificationCenter.current()
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Fasting Reminder", bundle: LanguageManager.bundle)
        content.body = String(localized: "Don't forget your intention to fast tomorrow (make-up day).", bundle: LanguageManager.bundle)
        content.sound = .default

        guard let eveDate = Calendar.current.date(byAdding: .day, value: -1, to: date) else { return }
        var dateComponents = Calendar.current.dateComponents([.year, .month, .day], from: eveDate)
        dateComponents.hour = 20
        dateComponents.minute = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
        let identifier = "fasting-eve-\(Int(date.timeIntervalSince1970))"
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        center.add(request)
    }

    func cancelFastingEveNotification(for date: Date) {
        let identifier = "fasting-eve-\(Int(date.timeIntervalSince1970))"
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }
}
