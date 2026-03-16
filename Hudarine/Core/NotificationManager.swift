import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()

    private let defaults = AppGroup.shared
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

    private func adhanSound(for prayerName: PrayerName) -> UNNotificationSound {
        let perPrayerKey = "adhanSound_\(prayerName.rawValue)"
        if let perPrayerRaw = UserDefaults.standard.string(forKey: perPrayerKey),
           let perPrayerSound = AdhanSound(rawValue: perPrayerRaw),
           perPrayerSound.isCustom {
            return UNNotificationSound(named: UNNotificationSoundName(rawValue: perPrayerSound.rawValue))
        }

        let fajrRaw = UserDefaults.standard.string(forKey: "selectedFajrAdhanSound") ?? FajrAdhanSound.sameAsRegular.rawValue
        let selectedFajr = FajrAdhanSound(rawValue: fajrRaw) ?? .sameAsRegular

        if prayerName == .fajr && selectedFajr == .fajrSpecial {
            return UNNotificationSound(named: UNNotificationSoundName(rawValue: "f1.mp3"))
        }

        let adhanRaw = UserDefaults.standard.string(forKey: "selectedAdhanSound") ?? AdhanSound.defaultSound.rawValue
        let selectedAdhan = AdhanSound(rawValue: adhanRaw) ?? .defaultSound

        guard selectedAdhan.isCustom else {
            return .default
        }

        return UNNotificationSound(named: UNNotificationSoundName(rawValue: selectedAdhan.rawValue))
    }

    func schedulePrayerNotifications(prayers: [PrayerEntry], mosqueName: String) {
        cancelPrayerNotifications()

        let center = UNUserNotificationCenter.current()

        for prayer in prayers {
            guard !prayer.isPassed,
                  prayer.name.isSalat,
                  isNotificationEnabled(for: prayer.name) else { continue }

            let content = UNMutableNotificationContent()
            content.title = "Time for \(prayer.name.rawValue)"
            content.body = "It is time for \(prayer.name.rawValue) prayer at \(mosqueName)."
            content.sound = adhanSound(for: prayer.name)

            let calendar = Calendar.current
            var dateComponents = DateComponents()
            dateComponents.hour = calendar.component(.hour, from: prayer.time)
            dateComponents.minute = calendar.component(.minute, from: prayer.time)

            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
            let identifier = "prayer-\(prayer.name.rawValue)"

            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
            center.add(request)
        }

        schedulePrayerWarnings(prayers: prayers, mosqueName: mosqueName)
    }

    func schedulePrayerWarnings(prayers: [PrayerEntry], mosqueName: String) {
        let center = UNUserNotificationCenter.current()

        for prayer in prayers {
            guard !prayer.isPassed,
                  prayer.name.isSalat,
                  isNotificationEnabled(for: prayer.name) else { continue }

            let warningDate = prayer.time.addingTimeInterval(-5 * 60)
            guard warningDate > Date() else { continue }

            let content = UNMutableNotificationContent()
            content.title = "\(prayer.name.rawValue) in 5 minutes"
            content.body = "\(prayer.name.rawValue) at \(mosqueName) in 5 minutes."
            content.sound = UNNotificationSound.default

            let calendar = Calendar.current
            var dateComponents = DateComponents()
            dateComponents.hour = calendar.component(.hour, from: warningDate)
            dateComponents.minute = calendar.component(.minute, from: warningDate)

            let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
            let identifier = "prayer-warning-\(prayer.name.rawValue)"

            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
            center.add(request)
        }
    }

    func rescheduleAllPrayerNotifications() {
        cancelPrayerNotifications()
    }

    func scheduleReminder(for habit: SunnahHabit) {
        guard isAuthorized, habit.reminderEnabled else { return }

        let center = UNUserNotificationCenter.current()
        let content = UNMutableNotificationContent()
        content.title = "Sunnah Reminder"
        content.body = "Time to complete: \(habit.titleEn)"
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
        content.title = "Fasting days to make up"
        content.body = "You have \(daysRemaining) day\(daysRemaining > 1 ? "s" : "") to make up before next Ramadan."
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
        content.title = "Fasting Reminder"
        content.body = "Don't forget your intention to fast tomorrow (make-up day)."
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
