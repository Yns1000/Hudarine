import SwiftUI

@Observable
final class MissedPrayersViewModel {
    private static let storageKey = "missedPrayersData"
    private static let accumulationKey = "isAutoAccumulationActive"
    private static let lastCheckKey = "lastAccumulationCheckDate"
    private static let accumulatedTodayKey = "accumulatedPrayersToday"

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
                clearAccumulatedToday()
            }
        }
    }

    private var lastAccumulationCheckDate: Date {
        get { UserDefaults.standard.object(forKey: Self.lastCheckKey) as? Date ?? Date() }
        set { UserDefaults.standard.set(newValue, forKey: Self.lastCheckKey) }
    }

    private var accumulatedToday: Set<String> {
        get {
            guard let data = UserDefaults.standard.data(forKey: Self.accumulatedTodayKey),
                  let decoded = try? JSONDecoder().decode(Set<String>.self, from: data)
            else { return [] }
            return decoded
        }
        set {
            if let encoded = try? JSONEncoder().encode(newValue) {
                UserDefaults.standard.set(encoded, forKey: Self.accumulatedTodayKey)
            }
        }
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
        let calendar = Calendar.current
        let lastCheck = lastAccumulationCheckDate

        let lastCheckDay = calendar.startOfDay(for: lastCheck)
        let todayStart = calendar.startOfDay(for: now)
        let daysBetween = calendar.dateComponents([.day], from: lastCheckDay, to: todayStart).day ?? 0

        var added = false

        if daysBetween > 0 {
            let fullDays = daysBetween - 1
            if fullDays > 0 {
                for name in MissedPrayersData.prayerNames {
                    data.counts[name, default: 0] += fullDays
                }
                data.totalInitial += fullDays * MissedPrayersData.prayerNames.count
                added = true
            }

            let yesterdayAccumulated = accumulatedToday
            for name in MissedPrayersData.prayerNames {
                if !yesterdayAccumulated.contains(name) {
                    incrementPrayerSilent(name)
                    added = true
                }
            }

            clearAccumulatedToday()
        }

        let salatPrayers = currentPrayers.filter { entry in
            let isFivePrayer: Bool
            switch entry.name {
            case .fajr, .dhuhr, .asr, .maghrib, .isha:
                isFivePrayer = true
            default:
                isFivePrayer = false
            }
            return isFivePrayer
        }

        var accumulated = accumulatedToday

        for prayer in salatPrayers {
            let prayerKey = prayer.name.rawValue == "Jumu'ah" ? "Dhuhr" : prayer.name.rawValue
            guard MissedPrayersData.prayerNames.contains(prayerKey) else { continue }
            guard !accumulated.contains(prayerKey) else { continue }

            if prayer.isPassed || prayer.time <= now {
                incrementPrayerSilent(prayerKey)
                accumulated.insert(prayerKey)
                added = true
            }
        }

        accumulatedToday = accumulated

        if added {
            hapticLight()
        }

        lastAccumulationCheckDate = now
    }

    private func clearAccumulatedToday() {
        accumulatedToday = []
    }

    func reset() {
        data = .empty
        clearAccumulatedToday()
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
