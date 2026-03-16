import Foundation

@Observable
final class QuranSettingsManager {
    static let shared = QuranSettingsManager()

    private let defaults = UserDefaults.standard

    var selectedReciter: String {
        didSet { defaults.set(selectedReciter, forKey: AppConstants.Keys.Quran.reciter) }
    }
    var selectedTranslation: String {
        didSet { defaults.set(selectedTranslation, forKey: AppConstants.Keys.Quran.translation) }
    }
    var arabicFontSize: Double {
        didSet { defaults.set(arabicFontSize, forKey: AppConstants.Keys.Quran.fontSize) }
    }
    var showTranslation: Bool {
        didSet { defaults.set(showTranslation, forKey: AppConstants.Keys.Quran.showTranslation) }
    }
    var enableTajweed: Bool {
        didSet { defaults.set(enableTajweed, forKey: AppConstants.Keys.Quran.enableTajweed) }
    }

    private init() {
        selectedReciter = defaults.string(forKey: AppConstants.Keys.Quran.reciter) ?? "ar.alafasy"
        selectedTranslation = defaults.string(forKey: AppConstants.Keys.Quran.translation) ?? "en.sahih"
        arabicFontSize = defaults.object(forKey: AppConstants.Keys.Quran.fontSize) as? Double ?? 28.0
        showTranslation = defaults.object(forKey: AppConstants.Keys.Quran.showTranslation) as? Bool ?? true
        enableTajweed = defaults.object(forKey: AppConstants.Keys.Quran.enableTajweed) as? Bool ?? true
    }
}
