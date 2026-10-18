import SwiftUI
import CoreLocation

@Observable
final class OnboardingViewModel: NSObject, CLLocationManagerDelegate {
    var locationPermissionStatus: CLAuthorizationStatus = .notDetermined
    var hasPushNotifications: Bool = false
    
    private var locationManager = CLLocationManager()
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationPermissionStatus = locationManager.authorizationStatus
        checkNotificationStatus()
    }
    
    func checkNotificationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.hasPushNotifications = settings.authorizationStatus == .authorized
            }
        }
    }
    
    func requestLocationPermission() {
        locationManager.requestWhenInUseAuthorization()
    }
    
    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.hasPushNotifications = granted
            }
        }
    }

    func requestPendingPermissions() {
        if locationPermissionStatus == .notDetermined {
            requestLocationPermission()
        }
        if !hasPushNotifications {
            requestNotificationPermission()
        }
    }
    
    func completeOnboarding() {
        UserDefaults.standard.set(true, forKey: AppConstants.Keys.hasCompletedOnboarding)
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        locationPermissionStatus = manager.authorizationStatus
    }
}
