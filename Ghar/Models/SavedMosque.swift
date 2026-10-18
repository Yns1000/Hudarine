import Foundation

struct SavedMosque: Codable, Identifiable, Hashable {
    var id: UUID
    let name: String
    let slug: String
    let localisation: String?
    let addedDate: Date
    let latitude: Double?
    let longitude: Double?

    init(id: UUID = UUID(), name: String, slug: String, localisation: String? = nil, addedDate: Date = Date(), latitude: Double? = nil, longitude: Double? = nil) {
        self.id = id
        self.name = name
        self.slug = slug
        self.localisation = localisation
        self.addedDate = addedDate
        self.latitude = latitude
        self.longitude = longitude
    }
}
