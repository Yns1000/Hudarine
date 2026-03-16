import SwiftUI

@Observable
final class MissedPrayersViewModel {
    private static let storageKey = "missedPrayersData"
    private static let accumulationKey = "isAutoAccumulationActive"
    private static let lastCheckKey = "lastAccumulationCheckDate"

    var data: MissedPrayersData {
        didSet { save() }
    }

    var showAddSheet = false

    var isAutoAccumulationActive: Bool {
        get { UserDefaults.standard.bool(forKey: Self.accumulationKey) }
        set {
            UserDefaults.standard.set(newValue, forKey: Self.accumulationKey)
            if newValue {
                UserDefaults.standard.set(Date(), forKey: Self.lastCheckKey)
            }
        }
    }

    private var lastAccumulationCheckDate: Date {
        get { UserDefaults.standard.object(forKey: Self.lastCheckKey) as? Date ?? Date() }
        set { UserDefaults.standard.set(newValue, forKey: Self.lastCheckKey) }
    }

    init() {
        if let saved = UserDefaults.standard.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode(MissedPrayersData.self, from: saved) {
            data = decoded
        } else {
            data = .empty
        }
    }

    var hasData: Bool {
        data.totalInitial > 0
    }

    var globalProgress: Double {
        data.progress
    }

    func remaining(for prayer: String) -> Int {
        data.counts[prayer] ?? 0
    }

    func decrementPrayer(_ prayer: String) {
        guard let current = data.counts[prayer], current > 0 else { return }
        data.counts[prayer] = current - 1
        hapticFeedback()
    }

    func incrementPrayer(_ prayer: String) {
        data.counts[prayer, default: 0] += 1
        data.totalInitial += 1
        hapticLight()
    }

    func incrementPrayerSilent(_ prayer: String) {
        data.counts[prayer, default: 0] += 1
        data.totalInitial += 1
    }

    func decrementFullDay() {
        for name in MissedPrayersData.prayerNames {
            if let current = data.counts[name], current > 0 {
                data.counts[name] = current - 1
            }
        }
        hapticSuccess()
    }

    func addDays(_ days: Int) {
        let prayersToAdd = days * 5
        for name in MissedPrayersData.prayerNames {
            data.counts[name, default: 0] += days
        }
        data.totalInitial += prayersToAdd
    }

    func addPrayersByDateRange(startDate: Date, endDate: Date) {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day], from: calendar.startOfDay(for: startDate), to: calendar.startOfDay(for: endDate))
        let days = max(0, (components.day ?? 0) + 1)
        guard days > 0 else { return }
        addDays(days)
    }

    func processAutoAccumulation(currentPrayers: [PrayerEntry]) {
        guard isAutoAccumulationActive else { return }

        let now = Date()
        let lastCheck = lastAccumulationCheckDate

        let salatPrayers = currentPrayers.filter { $0.name.isSalat && $0.name != .jumua }

        var added = false
        for prayer in salatPrayers {
            if prayer.time > lastCheck && prayer.time <= now {
                incrementPrayerSilent(prayer.name.rawValue)
                added = true
            }
        }

        if added {
            hapticLight()
        }

        lastAccumulationCheckDate = now
    }

    func reset() {
        data = .empty
    }

    var canDecrementFullDay: Bool {
        MissedPrayersData.prayerNames.allSatisfy { (data.counts[$0] ?? 0) > 0 }
    }

    private func save() {
        if let encoded = try? JSONEncoder().encode(data) {
            UserDefaults.standard.set(encoded, forKey: Self.storageKey)
        }
    }

    private func hapticFeedback() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    private func hapticLight() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func hapticSuccess() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
