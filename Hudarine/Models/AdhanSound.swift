import Foundation

enum AdhanSound: String, CaseIterable, Identifiable {
    case misharyAlafasy = "a9.mp3"
    case ahmadAlNafees = "a1.mp3"
    case mustafaOzcan = "a2.mp3"
    case mansourAlZahrani = "a11-mansour-al-zahrani.mp3"
    case defaultSound = "default"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .misharyAlafasy: return "Mishary Alafasy"
        case .ahmadAlNafees: return "Ahmad Al-Nafees"
        case .mustafaOzcan: return "Mustafa Özcan"
        case .mansourAlZahrani: return "Mansour Al-Zahrani"
        case .defaultSound: return "Default iOS Sound"
        }
    }

    var isCustom: Bool {
        self != .defaultSound
    }
}

enum FajrAdhanSound: String, CaseIterable, Identifiable {
    case fajrSpecial = "f1.mp3"
    case sameAsRegular = "same"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .fajrSpecial: return "Fajr Special Adhan"
        case .sameAsRegular: return "Same as Regular"
        }
    }
}
