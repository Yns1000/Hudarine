import Foundation

struct MissedFastsData: Codable {
    var totalMissed: Int
    var totalMadeUp: Int
    var logs: [FastingLog]

    struct FastingLog: Codable, Identifiable {
        var id: UUID
        var date: Date
        var type: LogType

        enum LogType: String, Codable {
            case missed
            case madeUp
        }
    }

    static var empty: MissedFastsData {
        MissedFastsData(totalMissed: 0, totalMadeUp: 0, logs: [])
    }

    var daysRemaining: Int {
        max(0, totalMissed - totalMadeUp)
    }

    var progress: Double {
        guard totalMissed > 0 else { return 0 }
        return min(1.0, Double(totalMadeUp) / Double(totalMissed))
    }
}
