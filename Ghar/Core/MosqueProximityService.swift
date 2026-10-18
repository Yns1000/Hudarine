import Foundation
import CoreLocation
import UserNotifications

@Observable
final class MosqueProximityService {
    static let shared = MosqueProximityService()

    var isFarFromMosque = false
    var distanceInKm: Double = 0
    var dismissedForToday = false

    private let locationManager = LocationManager.shared
    private let distanceThresholdKm: Double = 30
    private let checkIntervalMinutes: Double = 60
    private let notificationIdentifier = "mosque-proximity-warning"

    private var lastCheckDate: Date?

    private init() {}

    func checkProximity(to mosque: SavedMosque) {
        guard let mosqueLat = mosque.latitude,
              let mosqueLon = mosque.longitude,
              let userLocation = locationManager.location else {
            isFarFromMosque = false
            return
        }

        let mosqueLocation = CLLocation(latitude: mosqueLat, longitude: mosqueLon)
        let distance = userLocation.distance(from: mosqueLocation) / 1000.0
        distanceInKm = distance
        isFarFromMosque = distance > distanceThresholdKm

        if isFarFromMosque {
            scheduleProximityNotificationIfNeeded(mosqueName: mosque.name, distance: distance)
        } else {
            cancelProximityNotification()
        }
    }

    func dismissBanner() {
        dismissedForToday = true
        AppGroup.shared.set(
            Calendar.current.startOfDay(for: Date()).timeIntervalSince1970,
            forKey: "mosqueProximityDismissedDate"
        )
    }

    func resetDismissalIfNewDay() {
        let savedTimestamp = AppGroup.shared.double(forKey: "mosqueProximityDismissedDate")
        guard savedTimestamp > 0 else { return }

        let savedDate = Date(timeIntervalSince1970: savedTimestamp)
        if !Calendar.current.isDateInToday(savedDate) {
            dismissedForToday = false
            AppGroup.shared.removeObject(forKey: "mosqueProximityDismissedDate")
        }
    }

    var shouldShowBanner: Bool {
        isFarFromMosque && !dismissedForToday
    }

    var formattedDistance: String {
        if distanceInKm < 1 {
            return "\(Int(distanceInKm * 1000))m"
        }
        return String(format: "%.0fkm", distanceInKm)
    }

    private func scheduleProximityNotificationIfNeeded(mosqueName: String, distance: Double) {
        if let last = lastCheckDate,
           Date().timeIntervalSince(last) < checkIntervalMinutes * 60 {
            return
        }
        lastCheckDate = Date()

        let todayKey = "mosqueProximityNotifSentDate"
        let savedTimestamp = AppGroup.shared.double(forKey: todayKey)
        if savedTimestamp > 0 {
            let savedDate = Date(timeIntervalSince1970: savedTimestamp)
            if Calendar.current.isDateInToday(savedDate) { return }
        }

        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized else { return }

            let content = UNMutableNotificationContent()
            content.title = String(localized: "Main mosque seems far away", bundle: LanguageManager.bundle)
            content.body = String(
                format: String(localized: "You are %@km from your main mosque. Consider updating it to a closer one.", bundle: LanguageManager.bundle),
                String(format: "%.0f", distance)
            )
            content.sound = .default

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 30 * 60, repeats: false)
            let request = UNNotificationRequest(
                identifier: self.notificationIdentifier,
                content: content,
                trigger: trigger
            )
            center.add(request)

            DispatchQueue.main.async {
                AppGroup.shared.set(Date().timeIntervalSince1970, forKey: todayKey)
            }
        }
    }

    private func cancelProximityNotification() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [notificationIdentifier])
    }
}
