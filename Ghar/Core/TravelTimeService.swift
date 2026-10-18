import Foundation
import MapKit
import CoreLocation

struct TravelInfo: Equatable {
    let etaSeconds: TimeInterval
    let isWalking: Bool
    let leaveDate: Date
    let prayerName: String

    var etaMinutes: Int {
        max(1, Int((etaSeconds / 60).rounded()))
    }

    var formattedLeaveTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: leaveDate)
    }
}

final class TravelTimeService {
    static let shared = TravelTimeService()
    private init() {}

    private let minDistanceMeters: Double = 150
    private let maxDistanceMeters: Double = 30_000
    private let walkingThresholdMeters: Double = 1500
    private let bufferSeconds: TimeInterval = 5 * 60

    func travelInfo(to mosque: SavedMosque, from location: CLLocation, arrivalBy: Date, prayerName: String) async -> TravelInfo? {
        guard let latitude = mosque.latitude, let longitude = mosque.longitude else { return nil }

        let destination = CLLocation(latitude: latitude, longitude: longitude)
        let distance = location.distance(from: destination)
        guard distance > minDistanceMeters, distance <= maxDistanceMeters else { return nil }

        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: location.coordinate))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: destination.coordinate))
        let isWalking = distance < walkingThresholdMeters
        request.transportType = isWalking ? .walking : .automobile

        guard let response = try? await MKDirections(request: request).calculateETA() else { return nil }

        let leaveDate = arrivalBy.addingTimeInterval(-response.expectedTravelTime - bufferSeconds)
        return TravelInfo(
            etaSeconds: response.expectedTravelTime,
            isWalking: isWalking,
            leaveDate: leaveDate,
            prayerName: prayerName
        )
    }
}
