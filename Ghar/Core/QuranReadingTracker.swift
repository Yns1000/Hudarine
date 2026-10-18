import Foundation

@Observable
final class QuranReadingTracker {
    static let shared = QuranReadingTracker()

    private let defaults = UserDefaults.standard
    private var sessionStart: Date?
    private var refreshTick = 0

    private init() {}

    private func key(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd"
        return "quranReadingSeconds_\(formatter.string(from: date))"
    }

    func beginSession() {
        guard sessionStart == nil else { return }
        sessionStart = Date()
    }

    func endSession() {
        guard let start = sessionStart else { return }
        sessionStart = nil
        let elapsed = Int(Date().timeIntervalSince(start))
        guard elapsed > 0 else { return }
        let todayKey = key(for: start)
        defaults.set(defaults.integer(forKey: todayKey) + elapsed, forKey: todayKey)
        refreshTick += 1
    }

    var secondsToday: Int {
        _ = refreshTick
        var total = defaults.integer(forKey: key(for: Date()))
        if let start = sessionStart {
            total += Int(Date().timeIntervalSince(start))
        }
        return total
    }

    var minutesToday: Int {
        secondsToday / 60
    }

    var daysReadThisWeek: Int {
        _ = refreshTick
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        guard let weekStart = calendar.dateInterval(of: .weekOfYear, for: Date())?.start else { return 0 }

        var count = 0
        for offset in 0..<7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: weekStart), day <= Date() else { continue }
            var seconds = defaults.integer(forKey: key(for: day))
            if calendar.isDateInToday(day), let start = sessionStart {
                seconds += Int(Date().timeIntervalSince(start))
            }
            if seconds >= 60 {
                count += 1
            }
        }
        return count
    }

    var weekProgress: Double {
        Double(daysReadThisWeek) / 7.0
    }
}
