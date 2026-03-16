import SwiftUI

@Observable
final class FastingViewModel {
    private static let storageKey = "missedFastsData"
    private static let remindersKey = "fastingMonthlyReminders"
    private static let scheduledKey = "scheduledFasts"

    var data: MissedFastsData {
        didSet { save() }
    }

    var scheduledFasts: [Date] {
        didSet { saveScheduled() }
    }

    init() {
        if let saved = UserDefaults.standard.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode(MissedFastsData.self, from: saved) {
            data = decoded
        } else {
            data = .empty
        }

        if let savedDates = UserDefaults.standard.data(forKey: Self.scheduledKey),
           let decoded = try? JSONDecoder().decode([Date].self, from: savedDates) {
            scheduledFasts = decoded
        } else {
            scheduledFasts = []
        }
    }

    var hasData: Bool {
        data.totalMissed > 0
    }

    var daysRemaining: Int {
        data.daysRemaining
    }

    var progress: Double {
        data.progress
    }

    var isRamadan: Bool {
        let hijri = Calendar(identifier: .islamicUmmAlQura)
        return hijri.component(.month, from: Date()) == 9
    }

    var ramadanDayNumber: Int? {
        guard isRamadan else { return nil }
        let hijri = Calendar(identifier: .islamicUmmAlQura)
        return hijri.component(.day, from: Date())
    }

    var daysUntilNextRamadan: Int {
        let hijri = Calendar(identifier: .islamicUmmAlQura)
        let now = Date()
        let currentMonth = hijri.component(.month, from: now)
        let currentDay = hijri.component(.day, from: now)
        let currentYear = hijri.component(.year, from: now)

        var targetComponents = DateComponents()
        targetComponents.calendar = hijri

        if currentMonth < 9 {
            targetComponents.year = currentYear
        } else {
            targetComponents.year = currentYear + 1
        }
        targetComponents.month = 9
        targetComponents.day = 1

        guard let targetDate = hijri.date(from: targetComponents) else { return 0 }
        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: now), to: Calendar.current.startOfDay(for: targetDate)).day ?? 0
        return max(0, days)
    }

    var monthlyRemindersEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: Self.remindersKey) }
        set {
            UserDefaults.standard.set(newValue, forKey: Self.remindersKey)
            if newValue {
                NotificationManager.shared.scheduleFastingReminders(daysRemaining: daysRemaining)
            } else {
                NotificationManager.shared.cancelFastingReminders()
            }
        }
    }

    func addMissedDay() {
        data.totalMissed += 1
        data.logs.append(MissedFastsData.FastingLog(
            id: UUID(),
            date: Date(),
            type: .missed
        ))
        hapticFeedback()
        updateRemindersIfNeeded()
    }

    func catchUpDay() {
        guard data.totalMadeUp < data.totalMissed else { return }
        data.totalMadeUp += 1
        data.logs.append(MissedFastsData.FastingLog(
            id: UUID(),
            date: Date(),
            type: .madeUp
        ))
        if daysRemaining == 0 {
            hapticSuccess()
        } else {
            hapticFeedback()
        }
        updateRemindersIfNeeded()
    }

    func addMissedDays(_ count: Int) {
        guard count > 0 else { return }
        data.totalMissed += count
        for _ in 0..<count {
            data.logs.append(MissedFastsData.FastingLog(
                id: UUID(),
                date: Date(),
                type: .missed
            ))
        }
        hapticFeedback()
        updateRemindersIfNeeded()
    }

    func reset() {
        data = .empty
        if monthlyRemindersEnabled {
            NotificationManager.shared.cancelFastingReminders()
        }
    }

    var recentLogs: [MissedFastsData.FastingLog] {
        Array(data.logs.suffix(15).reversed())
    }

    func scheduleFast(on date: Date) {
        let normalized = Calendar.current.startOfDay(for: date)
        guard !scheduledFasts.contains(where: { Calendar.current.isDate($0, inSameDayAs: normalized) }) else { return }
        scheduledFasts.append(normalized)
        NotificationManager.shared.scheduleFastingEveNotification(for: normalized)
        hapticFeedback()
    }

    func unscheduleFast(on date: Date) {
        let normalized = Calendar.current.startOfDay(for: date)
        scheduledFasts.removeAll { Calendar.current.isDate($0, inSameDayAs: normalized) }
        NotificationManager.shared.cancelFastingEveNotification(for: normalized)
        hapticFeedback()
    }

    func isDateScheduled(_ date: Date) -> Bool {
        scheduledFasts.contains { Calendar.current.isDate($0, inSameDayAs: date) }
    }

    private func updateRemindersIfNeeded() {
        guard monthlyRemindersEnabled else { return }
        NotificationManager.shared.scheduleFastingReminders(daysRemaining: daysRemaining)
    }

    private func save() {
        if let encoded = try? JSONEncoder().encode(data) {
            UserDefaults.standard.set(encoded, forKey: Self.storageKey)
        }
    }

    private func saveScheduled() {
        if let encoded = try? JSONEncoder().encode(scheduledFasts) {
            UserDefaults.standard.set(encoded, forKey: Self.scheduledKey)
        }
    }

    private func hapticFeedback() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    private func hapticSuccess() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
