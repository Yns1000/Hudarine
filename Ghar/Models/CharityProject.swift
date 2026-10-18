import Foundation

struct CharityProject: Identifiable, Codable {
    let id: UUID
    let name: String
    let description: String
    let instagramURL: String
    let donationURL: String
    let themeColorHex: String
    
    init(id: UUID = UUID(), name: String, description: String, instagramURL: String, donationURL: String, themeColorHex: String) {
        self.id = id
        self.name = name
        self.description = description
        self.instagramURL = instagramURL
        self.donationURL = donationURL
        self.themeColorHex = themeColorHex
    }
}
