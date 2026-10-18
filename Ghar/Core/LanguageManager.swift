import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case system = "system"
    case en = "en"
    case fr = "fr"
    case ar = "ar"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "Automatique"
        case .en: return "English"
        case .fr: return "Français"
        case .ar: return "العربية"
        }
    }

    var flag: String {
        switch self {
        case .system: return "globe"
        case .en: return "🇬🇧"
        case .fr: return "🇫🇷"
        case .ar: return "🇸🇦"
        }
    }

    var resolvedCode: String {
        switch self {
        case .system:
            return Bundle.main.preferredLocalizations.first ?? "en"
        case .en, .fr, .ar:
            return rawValue
        }
    }

    var locale: Locale {
        Locale(identifier: resolvedCode)
    }

    var layoutDirection: LayoutDirection {
        resolvedCode == "ar" ? .rightToLeft : .leftToRight
    }
}

@Observable
final class LanguageManager {
    static let shared = LanguageManager()

    var currentLanguage: AppLanguage = .system
    private(set) var languageBundle: Bundle = .main

    static var bundle: Bundle { shared.languageBundle }
    static var locale: Locale { shared.currentLanguage.locale }
    static var current: AppLanguage { shared.currentLanguage }
    static var layoutDirection: LayoutDirection { shared.currentLanguage.layoutDirection }

    private init() {
        let raw = UserDefaults.standard.string(forKey: "appLanguage") ?? AppLanguage.system.rawValue
        currentLanguage = AppLanguage(rawValue: raw) ?? .system
        languageBundle = Self.resolveBundle(for: currentLanguage)
    }

    func update(to language: AppLanguage) {
        currentLanguage = language
        languageBundle = Self.resolveBundle(for: language)
        UserDefaults.standard.set(language.rawValue, forKey: "appLanguage")
    }

    private static func resolveBundle(for language: AppLanguage) -> Bundle {
        let code = language.resolvedCode
        if let path = Bundle.main.path(forResource: code, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return bundle
        }
        if let path = Bundle.main.path(forResource: "Base", ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return bundle
        }
        return .main
    }
}
