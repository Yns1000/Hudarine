import SwiftUI
import WidgetKit

enum AppTheme: String, CaseIterable, Identifiable {
    case emerald
    case gold
    case ruby
    case ocean
    case amethyst
    case midnight
    case rose
    case slate

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .emerald: return "Emerald"
        case .gold: return "Gold"
        case .ruby: return "Ruby"
        case .ocean: return "Ocean"
        case .amethyst: return "Amethyst"
        case .midnight: return "Midnight"
        case .rose: return "Rose"
        case .slate: return "Slate"
        }
    }

    var primaryHex: (dark: String, light: String) {
        switch self {
        case .emerald: return ("296B54", "1F4E3D")
        case .gold: return ("B8862D", "9A6F1E")
        case .ruby: return ("B83A3A", "9B2C2C")
        case .ocean: return ("2B6CB0", "1E4E8C")
        case .amethyst: return ("7B5EA7", "5F3D8E")
        case .midnight: return ("3A4A6B", "2C3A57")
        case .rose: return ("B85A6A", "9B4555")
        case .slate: return ("5A6B7B", "4A5A6A")
        }
    }

    var primaryLightHex: (dark: String, light: String) {
        switch self {
        case .emerald: return ("43936C", "347259")
        case .gold: return ("D4A84B", "BF9635")
        case .ruby: return ("E05252", "C74343")
        case .ocean: return ("4C9ADB", "3B7FC4")
        case .amethyst: return ("9B7EC8", "8363B0")
        case .midnight: return ("5A7AAB", "4A6A9B")
        case .rose: return ("D87A8A", "C56575")
        case .slate: return ("7A8B9B", "6A7B8B")
        }
    }

    var primaryDeepHex: (dark: String, light: String) {
        switch self {
        case .emerald: return ("133A2B", "0D2B20")
        case .gold: return ("5C4315", "3D2D0E")
        case .ruby: return ("5C1A1A", "3D1111")
        case .ocean: return ("152E4D", "0E1F33")
        case .amethyst: return ("2E1F47", "1F1530")
        case .midnight: return ("1A2235", "111827")
        case .rose: return ("4D1F28", "33141A")
        case .slate: return ("2A3540", "1F2A33")
        }
    }

    var widgetGradientRGB: [(Double, Double, Double)] {
        switch self {
        case .emerald: return [(0.07, 0.23, 0.17), (0.04, 0.13, 0.09), (0.03, 0.08, 0.06)]
        case .gold: return [(0.25, 0.18, 0.06), (0.15, 0.10, 0.03), (0.10, 0.07, 0.02)]
        case .ruby: return [(0.25, 0.08, 0.08), (0.15, 0.04, 0.04), (0.10, 0.03, 0.03)]
        case .ocean: return [(0.07, 0.15, 0.27), (0.03, 0.09, 0.18), (0.02, 0.06, 0.12)]
        case .amethyst: return [(0.16, 0.10, 0.25), (0.09, 0.06, 0.16), (0.06, 0.04, 0.10)]
        case .midnight: return [(0.10, 0.12, 0.20), (0.06, 0.07, 0.13), (0.04, 0.05, 0.09)]
        case .rose: return [(0.25, 0.10, 0.14), (0.15, 0.06, 0.08), (0.10, 0.04, 0.05)]
        case .slate: return [(0.14, 0.17, 0.20), (0.08, 0.10, 0.13), (0.05, 0.07, 0.09)]
        }
    }

    var color: Color {
        let hex = primaryHex
        return Color(uiColor: UIColor { tc in
            tc.userInterfaceStyle == .dark ? UIColor(hex: hex.dark) : UIColor(hex: hex.light)
        })
    }

    var lightColor: Color {
        let hex = primaryLightHex
        return Color(uiColor: UIColor { tc in
            tc.userInterfaceStyle == .dark ? UIColor(hex: hex.dark) : UIColor(hex: hex.light)
        })
    }

    var deepColor: Color {
        let hex = primaryDeepHex
        return Color(uiColor: UIColor { tc in
            tc.userInterfaceStyle == .dark ? UIColor(hex: hex.dark) : UIColor(hex: hex.light)
        })
    }

    static var current: AppTheme {
        let shared = UserDefaults(suiteName: "group.hudarine.app")
        let raw = shared?.string(forKey: "selectedAppTheme")
            ?? UserDefaults.standard.string(forKey: "selectedAppTheme")
            ?? AppTheme.emerald.rawValue
        return AppTheme(rawValue: raw) ?? .emerald
    }

    static func setCurrent(_ theme: AppTheme) {
        UserDefaults.standard.set(theme.rawValue, forKey: "selectedAppTheme")
        UserDefaults(suiteName: "group.hudarine.app")?.set(theme.rawValue, forKey: "selectedAppTheme")
        WidgetCenter.shared.reloadAllTimelines()
    }
}
