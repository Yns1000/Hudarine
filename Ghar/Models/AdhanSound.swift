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
        case .misharyAlafasy: return String(localized: "Mishary Alafasy", bundle: LanguageManager.bundle)
        case .ahmadAlNafees: return String(localized: "Ahmad Al-Nafees", bundle: LanguageManager.bundle)
        case .mustafaOzcan: return String(localized: "Mustafa Özcan", bundle: LanguageManager.bundle)
        case .mansourAlZahrani: return String(localized: "Mansour Al-Zahrani", bundle: LanguageManager.bundle)
        case .defaultSound: return String(localized: "Default iOS Sound", bundle: LanguageManager.bundle)
        }
    }

    var isCustom: Bool {
        self != .defaultSound
    }

    // Silence en tête du fichier source (mesuré), sauté à la lecture de l'aperçu.
    var previewLeadIn: TimeInterval {
        switch self {
        case .ahmadAlNafees: return 9.0
        default: return 0
        }
    }
}

enum FajrAdhanSound: String, CaseIterable, Identifiable {
    case fajrSpecial = "f1.mp3"
    case sameAsRegular = "same"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .fajrSpecial: return String(localized: "Fajr Special Adhan", bundle: LanguageManager.bundle)
        case .sameAsRegular: return String(localized: "Same as Regular", bundle: LanguageManager.bundle)
        }
    }
}
