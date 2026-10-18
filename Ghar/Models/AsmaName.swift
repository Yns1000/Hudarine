import Foundation

struct AsmaName: Codable, Identifiable {
    let number: Int
    let name: String
    let transliteration: String
    let en: AsmaTranslation
    let audioFile: String

    var id: Int { number }
}

struct AsmaTranslation: Codable {
    let meaning: String
}
