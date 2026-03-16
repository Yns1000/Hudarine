import Foundation

struct SavedMosque: Codable, Identifiable, Hashable {
    var id: UUID
    let name: String
    let slug: String
    let localisation: String?
    let addedDate: Date

    init(name: String, slug: String, localisation: String? = nil) {
        self.id = UUID()
        self.name = name
        self.slug = slug
        self.localisation = localisation
        self.addedDate = Date()
    }
}
