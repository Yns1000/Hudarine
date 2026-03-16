import Foundation
import UIKit
import SwiftUI
import CoreLocation

@Observable
final class QiblaViewModel {
    private let qiblaService = QiblaService.shared
    let locationManager = LocationManager.shared
    
    private var wasAligned = false

    var heading: Double { return qiblaService.heading }
    var qiblaDirection: Double { return qiblaService.qiblaDirection }
    var isAligned: Bool { return qiblaService.isAligned }
    var distanceString: String { return qiblaService.distanceString }
    var locationName: String { return qiblaService.locationName }
    
    var isLocationAuthorized: Bool {
        let status = locationManager.authorizationStatus
        return status == .authorizedWhenInUse || status == .authorizedAlways
    }
    
    var locationDeclined: Bool {
        let status = locationManager.authorizationStatus
        return status == .denied || status == .restricted
    }
    
    init() {
        heavyHaptic.prepare()
        rigidHaptic.prepare()
        softHaptic.prepare()
    }
    
    func onAppear() {
        qiblaService.start()
    }
    
    func onDisappear() {
        qiblaService.stop()
        wasAligned = false
    }
    
    func requestPermission() {
        locationManager.requestPermission()
    }
    
    func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
    
    private let heavyHaptic = UIImpactFeedbackGenerator(style: .heavy)
    private let rigidHaptic = UIImpactFeedbackGenerator(style: .rigid)
    private let softHaptic = UIImpactFeedbackGenerator(style: .soft)
    
    private var lastHapticTime: Date = .distantPast

    func triggerHapticsIfAligned() {
        let diff = abs((qiblaService.heading - qiblaService.qiblaDirection + 540).truncatingRemainder(dividingBy: 360) - 180)
        
        if diff <= 2.0 {
            if !wasAligned {
                heavyHaptic.impactOccurred()
                wasAligned = true
            }
        } else {
            wasAligned = false
            
            if diff <= 30.0 {
                let now = Date()
                let interval = max(0.2, (diff / 30.0)) 
                
                if now.timeIntervalSince(lastHapticTime) > interval {
                    lastHapticTime = now
                    if diff <= 10.0 {
                        rigidHaptic.impactOccurred()
                    } else {
                        softHaptic.impactOccurred()
                    }
                }
            }
        }
    }
}
