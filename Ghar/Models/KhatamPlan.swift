import Foundation

struct KhatamPlan: Codable, Equatable {
    let id: UUID
    let startDate: Date
    let targetEndDate: Date
    var ayahsRead: Int

    static let totalAyahs = 6236

    var progress: Double {
        guard Self.totalAyahs > 0 else { return 0 }
        return min(Double(ayahsRead) / Double(Self.totalAyahs), 1.0)
    }

    var remainingAyahs: Int {
        max(Self.totalAyahs - ayahsRead, 0)
    }

    var isCompleted: Bool {
        ayahsRead >= Self.totalAyahs
    }

    var dailyTarget: Int {
        let remaining = remainingAyahs
        guard remaining > 0 else { return 0 }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let end = calendar.startOfDay(for: targetEndDate)
        let daysLeft = max(calendar.dateComponents([.day], from: today, to: end).day ?? 1, 1)

        return max(Int(ceil(Double(remaining) / Double(daysLeft))), 1)
    }

    var daysRemaining: Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let end = calendar.startOfDay(for: targetEndDate)
        return max(calendar.dateComponents([.day], from: today, to: end).day ?? 0, 0)
    }

    var percentComplete: Int {
        Int(progress * 100)
    }

    static func create(durationDays: Int) -> KhatamPlan {
        let start = Date()
        let end = Calendar.current.date(byAdding: .day, value: durationDays, to: start) ?? start
        return KhatamPlan(
            id: UUID(),
            startDate: start,
            targetEndDate: end,
            ayahsRead: 0
        )
    }
}
