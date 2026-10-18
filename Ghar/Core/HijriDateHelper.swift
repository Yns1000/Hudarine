import Foundation

enum HijriDateHelper {
    static let adjustmentKey = "hijriAdjustment"

    static var adjustmentDays: Int {
        UserDefaults(suiteName: AppConstants.appGroupSuiteName)?.integer(forKey: adjustmentKey) ?? 0
    }

    static func setAdjustment(_ days: Int) {
        UserDefaults(suiteName: AppConstants.appGroupSuiteName)?.set(days, forKey: adjustmentKey)
    }

    static func adjusted(_ date: Date = Date()) -> Date {
        let days = adjustmentDays
        guard days != 0 else { return date }
        return Calendar.current.date(byAdding: .day, value: days, to: date) ?? date
    }
}
