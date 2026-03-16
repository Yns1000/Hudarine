import Foundation

struct MissedPrayersData: Codable {
    var counts: [String: Int]
    var totalInitial: Int

    static let prayerNames = ["Fajr", "Dhuhr", "Asr", "Maghrib", "Isha"]

    static var empty: MissedPrayersData {
        MissedPrayersData(
            counts: Dictionary(uniqueKeysWithValues: prayerNames.map { ($0, 0) }),
            totalInitial: 0
        )
    }

    var totalRemaining: Int {
        counts.values.reduce(0, +)
    }

    var totalCompleted: Int {
        max(0, totalInitial - totalRemaining)
    }

    var progress: Double {
        guard totalInitial > 0 else { return 0 }
        return Double(totalCompleted) / Double(totalInitial)
    }
}
