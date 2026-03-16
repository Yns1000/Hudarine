import AppIntents
import ActivityKit

struct EndPrayerActivityIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "End Prayer Activity"

    func perform() async throws -> some IntentResult {
        for activity in Activity<PrayerAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        return .result()
    }
}
