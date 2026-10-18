import Foundation
#if canImport(ActivityKit)
import ActivityKit

// Pure structure de données transmise à ActivityKit (contexte non-isolé) :
// nonisolated pour être utilisable hors du main actor (isolation par défaut du projet).
public nonisolated struct PrayerAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var prayerName: String
        public var prayerIcon: String
        public var targetDate: Date
        public var isTime: Bool
        public var headerLabel: String
        public var countdownLabel: String
        public var nowLabel: String
        public var itsTimeLabel: String
        public var iqamaDate: Date?
        public var iqamaLabel: String

        public init(
            prayerName: String,
            prayerIcon: String,
            targetDate: Date,
            isTime: Bool = false,
            headerLabel: String = "NEXT PRAYER",
            countdownLabel: String = "IN",
            nowLabel: String = "NOW",
            itsTimeLabel: String = "IT'S TIME",
            iqamaDate: Date? = nil,
            iqamaLabel: String = "Iqama"
        ) {
            self.prayerName = prayerName
            self.prayerIcon = prayerIcon
            self.targetDate = targetDate
            self.isTime = isTime
            self.headerLabel = headerLabel
            self.countdownLabel = countdownLabel
            self.nowLabel = nowLabel
            self.itsTimeLabel = itsTimeLabel
            self.iqamaDate = iqamaDate
            self.iqamaLabel = iqamaLabel
        }
    }

    public var mosqueName: String

    public init(mosqueName: String) {
        self.mosqueName = mosqueName
    }
}
#endif
