import Foundation

enum CalculationMethod: String, CaseIterable, Identifiable {
    case mwl = "MWL"
    case isna = "ISNA"
    case egypt = "Egypt"
    case makkah = "Makkah"
    case karachi = "Karachi"
    case uoif = "UOIF"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .mwl: return String(localized: "Muslim World League", bundle: LanguageManager.bundle)
        case .isna: return String(localized: "ISNA (North America)", bundle: LanguageManager.bundle)
        case .egypt: return String(localized: "Egyptian Authority", bundle: LanguageManager.bundle)
        case .makkah: return String(localized: "Umm Al-Qura (Makkah)", bundle: LanguageManager.bundle)
        case .karachi: return String(localized: "University of Karachi", bundle: LanguageManager.bundle)
        case .uoif: return String(localized: "UOIF (France)", bundle: LanguageManager.bundle)
        }
    }

    var fajrAngle: Double {
        switch self {
        case .mwl: return 18.0
        case .isna: return 15.0
        case .egypt: return 19.5
        case .makkah: return 18.5
        case .karachi: return 18.0
        case .uoif: return 12.0
        }
    }

    var ishaAngle: Double {
        switch self {
        case .mwl: return 17.0
        case .isna: return 15.0
        case .egypt: return 17.5
        case .makkah: return 0
        case .karachi: return 18.0
        case .uoif: return 12.0
        }
    }

    var ishaFixedMinutes: Int? {
        switch self {
        case .makkah: return 90
        default: return nil
        }
    }
}
