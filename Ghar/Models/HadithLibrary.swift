import Foundation

struct HadithCollection: Identifiable, Hashable {
    let id: String
    let icon: String
    let arabicTitle: String

    var localizedName: String {
        String(localized: String.LocalizationValue(displayKey), bundle: LanguageManager.bundle)
    }

    private var displayKey: String {
        switch id {
        case "bukhari": return "Sahih al-Bukhari"
        case "muslim": return "Sahih Muslim"
        case "nawawi": return "40 Hadith Nawawi"
        case "qudsi": return "40 Hadith Qudsi"
        case "abudawud": return "Sunan Abu Dawud"
        case "ibnmajah": return "Sunan Ibn Majah"
        case "nasai": return "Sunan an-Nasai"
        case "malik": return "Muwatta Malik"
        default: return id
        }
    }

    static let all: [HadithCollection] = [
        HadithCollection(id: "bukhari", icon: "book.closed.fill", arabicTitle: "صحيح البخاري"),
        HadithCollection(id: "muslim", icon: "book.closed.fill", arabicTitle: "صحيح مسلم"),
        HadithCollection(id: "nawawi", icon: "book.fill", arabicTitle: "الأربعون النووية"),
        HadithCollection(id: "qudsi", icon: "book.fill", arabicTitle: "الأحاديث القدسية"),
        HadithCollection(id: "abudawud", icon: "books.vertical.fill", arabicTitle: "سنن أبي داود"),
        HadithCollection(id: "ibnmajah", icon: "books.vertical.fill", arabicTitle: "سنن ابن ماجه"),
        HadithCollection(id: "nasai", icon: "books.vertical.fill", arabicTitle: "سنن النسائي"),
        HadithCollection(id: "malik", icon: "book.fill", arabicTitle: "موطأ مالك")
    ]
}

struct HadithSectionInfo: Identifiable {
    let number: Int
    let name: String
    let firstNumber: Int
    let lastNumber: Int

    var id: Int { number }

    var count: Int {
        max(0, lastNumber - firstNumber + 1)
    }
}

struct LibraryHadith: Codable, Identifiable {
    let number: Double
    // Numéro canonique du recueil (champ "arabicnumber" de l'API). Pour Sahih Muslim,
    // le numéro API est séquentiel et ne correspond PAS à la numérotation de référence.
    let canonical: Double?
    let arabicText: String
    let translationText: String
    let grades: [String]

    var id: Double { number }

    var displayNumber: String {
        Self.format(canonical ?? number)
    }

    // 2657.01 -> "2657a", 2657.02 -> "2657b" (sous-versions, comme sunnah.com), 772 -> "772"
    static func format(_ value: Double) -> String {
        let whole = Int(value)
        let fraction = Int((value - Double(whole)) * 100 + 0.5)
        guard fraction > 0 else { return String(whole) }
        guard fraction <= 26,
              let letter = UnicodeScalar(96 + fraction).map({ String(Character($0)) }) else {
            return String(value)
        }
        return "\(whole)\(letter)"
    }
}

struct RawHadithSection: Decodable {
    struct RawHadith: Decodable {
        let hadithnumber: FlexibleNumber
        let arabicnumber: FlexibleNumber?
        let text: String
        let grades: [RawGrade]?
    }

    struct RawGrade: Decodable {
        let name: String?
        let grade: String?
    }

    let hadiths: [RawHadith]
}

struct FlexibleNumber: Decodable {
    let value: Double

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let double = try? container.decode(Double.self) {
            value = double
        } else if let string = try? container.decode(String.self), let double = Double(string) {
            value = double
        } else {
            value = 0
        }
    }
}
