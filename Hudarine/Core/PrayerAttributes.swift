import Foundation
#if canImport(ActivityKit)
import ActivityKit

public struct PrayerAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var prayerName: String
        public var prayerIcon: String
        public var targetDate: Date
        public var isTime: Bool
        
        public init(prayerName: String, prayerIcon: String, targetDate: Date, isTime: Bool = false) {
            self.prayerName = prayerName
            self.prayerIcon = prayerIcon
            self.targetDate = targetDate
            self.isTime = isTime
        }
    }

    public var mosqueName: String
    
    public init(mosqueName: String) {
        self.mosqueName = mosqueName
    }
}
#endif
