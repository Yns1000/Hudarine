import Foundation

struct Surah: Decodable, Identifiable, Hashable {
    let number: Int
    let name: String
    let englishName: String
    let englishNameTranslation: String
    let numberOfAyahs: Int
    let revelationType: String

    var id: Int { number }

    var localizedTranslation: String {
        String(localized: String.LocalizationValue(englishNameTranslation), bundle: LanguageManager.bundle)
    }

    var localizedRevelationType: String {
        String(localized: String.LocalizationValue(revelationType), bundle: LanguageManager.bundle)
    }
}

struct Ayah: Decodable, Identifiable {
    let number: Int
    let text: String
    let numberInSurah: Int
    let audio: String?
    let audioSecondary: [String]?

    var id: Int { number }
}

struct SurahListResponse: Decodable {
    let code: Int
    let status: String
    let data: [Surah]
}

struct EditionData: Decodable {
    let number: Int
    let name: String
    let englishName: String
    let englishNameTranslation: String
    let revelationType: String
    let numberOfAyahs: Int
    let ayahs: [Ayah]
    let edition: Edition
}

struct Edition: Decodable {
    let identifier: String
    let language: String
    let name: String
    let englishName: String
    let type: String
}

struct SurahDetailResponse: Decodable {
    let code: Int
    let status: String
    let data: [EditionData]
}

struct AyahViewData: Identifiable, Equatable, Codable {
    let numberInSurah: Int
    let arabicText: String
    let translationText: String
    let audioUrl: String

    var id: Int { numberInSurah }

    static func == (lhs: AyahViewData, rhs: AyahViewData) -> Bool {
        lhs.numberInSurah == rhs.numberInSurah
    }
}

struct QuranEdition: Decodable, Identifiable, Hashable {
    let identifier: String
    let language: String
    let name: String
    let englishName: String
    let format: String
    let type: String

    var id: String { identifier }
}

struct EditionListResponse: Decodable {
    let code: Int
    let status: String
    let data: [QuranEdition]
}
