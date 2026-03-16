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
        case .mwl: return "Muslim World League"
        case .isna: return "ISNA (North America)"
        case .egypt: return "Egyptian Authority"
        case .makkah: return "Umm Al-Qura (Makkah)"
        case .karachi: return "University of Karachi"
        case .uoif: return "UOIF (France)"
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
