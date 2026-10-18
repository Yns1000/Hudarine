import AppIntents
import ActivityKit
import Foundation

extension Notification.Name {
    static let prayerActivityDismissed = Notification.Name("prayerActivityDismissed")
}

enum PrayerActivityDismissal {
    static let key = "dismissedActivityTargetTime"

    static func markDismissed(targetDate: Date) {
        UserDefaults(suiteName: AppConstants.appGroupSuiteName)?
            .set(targetDate.timeIntervalSince1970, forKey: key)
    }

    static func isDismissed(targetDate: Date) -> Bool {
        guard let stored = UserDefaults(suiteName: AppConstants.appGroupSuiteName)?
            .double(forKey: key), stored > 0 else { return false }
        return abs(stored - targetDate.timeIntervalSince1970) < 60
    }

    static func clear() {
        UserDefaults(suiteName: AppConstants.appGroupSuiteName)?.removeObject(forKey: key)
    }
}

struct EndPrayerActivityIntent: LiveActivityIntent {
    // Exigences du protocole AppIntent : nonisolated pour que la conformité ne traverse
    // pas l'isolation main-actor (isolation par défaut du projet).
    nonisolated static var title: LocalizedStringResource { "End Prayer Activity" }
    nonisolated static var openAppWhenRun: Bool { false }

    @MainActor
    func perform() async throws -> some IntentResult {
        for activity in Activity<PrayerAttributes>.activities {
            PrayerActivityDismissal.markDismissed(targetDate: activity.content.state.targetDate)
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        NotificationCenter.default.post(name: .prayerActivityDismissed, object: nil)
        return .result()
    }
}
