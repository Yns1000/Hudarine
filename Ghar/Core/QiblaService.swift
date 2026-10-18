import Foundation
import CoreLocation
import CoreMotion
import MapKit

@Observable
final class QiblaService: NSObject, CLLocationManagerDelegate {
    static let shared = QiblaService()
    
    private let meccaLocation = CLLocation(latitude: 21.422487, longitude: 39.826206)
    private let locationManager = CLLocationManager()
    private let motionManager = CMMotionManager()
    
    var heading: Double = 0.0
    var qiblaDirection: Double = 0.0
    var isAligned: Bool = false
    var distanceString: String = ""
    var locationName: String = "Locating..."
    var authorizationStatus: CLAuthorizationStatus = .notDetermined
    
    private var lastGeocodedLocation: CLLocation?
    private var isStarted = false

    override private init() {
        super.init()
        self.authorizationStatus = locationManager.authorizationStatus
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.headingFilter = 1
    }

    func start() {
        guard !isStarted else { return }
        locationManager.startUpdatingLocation()
        locationManager.startUpdatingHeading()
        startMotionUpdates()
        isStarted = true
    }

    func stop() {
        locationManager.stopUpdatingLocation()
        locationManager.stopUpdatingHeading()
        motionManager.stopDeviceMotionUpdates()
        isStarted = false
    }

    func requestPermission() {
        locationManager.requestWhenInUseAuthorization()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        if authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways {
            start()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        
        let distance = location.distance(from: meccaLocation)
        distanceString = formatDistance(distance)
        qiblaDirection = calculateBearing(from: location, to: meccaLocation)
        
        if shouldGeocode(location) {
            lastGeocodedLocation = location
            Task {
                await updateLocationName(for: location)
            }
        }
    }

    private func startMotionUpdates() {
        guard motionManager.isDeviceMotionAvailable else { return }

        motionManager.deviceMotionUpdateInterval = 1.0 / 60.0
        motionManager.showsDeviceMovementDisplay = true

        let referenceFrame: CMAttitudeReferenceFrame = CMMotionManager
            .availableAttitudeReferenceFrames()
            .contains(.xTrueNorthZVertical)
            ? .xTrueNorthZVertical
            : .xMagneticNorthZVertical

        motionManager.startDeviceMotionUpdates(using: referenceFrame, to: .main) { [weak self] motion, error in
            guard let self = self, let motion = motion, error == nil else { return }
            
            let rawHeading = motion.heading
            let normalizedHeading = rawHeading >= 0 ? rawHeading : rawHeading + 360
            
            DispatchQueue.main.async {
                self.updateHeadingAndAlignment(normalizedHeading)
            }
        }
    }

    private func updateHeadingAndAlignment(_ currentHeading: Double) {
        self.heading = currentHeading
        
        let difference = abs((currentHeading - qiblaDirection + 540).truncatingRemainder(dividingBy: 360) - 180)
        self.isAligned = difference <= 2.0
    }

    private func formatDistance(_ meters: Double) -> String {
        let kilometers = meters / 1000.0
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        
        if let formatted = formatter.string(from: NSNumber(value: kilometers)) {
            return "\(formatted) km"
        }
        return "\(Int(kilometers)) km"
    }

    private func shouldGeocode(_ location: CLLocation) -> Bool {
        guard let last = lastGeocodedLocation else { return true }
        return location.distance(from: last) > 5000
    }

    @MainActor
    private func updateLocationName(for location: CLLocation) async {
        let geocoder = CLGeocoder()
        do {
            let placemarks = try await geocoder.reverseGeocodeLocation(location)
            if let placemark = placemarks.first {
                let city = placemark.locality ?? placemark.subAdministrativeArea ?? ""
                let country = placemark.country ?? ""
                if !city.isEmpty && !country.isEmpty {
                    self.locationName = "\(city), \(country)"
                } else if !city.isEmpty {
                    self.locationName = city
                } else if !country.isEmpty {
                    self.locationName = country
                }
            }
        } catch {
        }
    }

    private func calculateBearing(from source: CLLocation, to destination: CLLocation) -> Double {
        let lat1 = source.coordinate.latitude * .pi / 180.0
        let lon1 = source.coordinate.longitude * .pi / 180.0
        let lat2 = destination.coordinate.latitude * .pi / 180.0
        let lon2 = destination.coordinate.longitude * .pi / 180.0
        
        let dLon = lon2 - lon1
        
        let y = sin(dLon) * cos(lat2)
        let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
        
        let radiansBearing = atan2(y, x)
        var degreesBearing = radiansBearing * 180.0 / .pi
        
        if degreesBearing < 0 {
            degreesBearing += 360
        }
        
        return degreesBearing
    }
}
