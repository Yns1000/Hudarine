import Foundation

@Observable
final class QuranViewModel {
    private let service = QuranService.shared
    private let defaults = UserDefaults.standard

    var surahs: [Surah] = []
    var searchText = ""
    var isLoading = false
    var errorMessage: String?
    var filterMode: FilterMode = .all

    enum FilterMode: String, CaseIterable {
        case all = "All"
        case favorites = "Favorites"

        var label: String {
            switch self {
            case .all: return String(localized: "All", bundle: LanguageManager.bundle)
            case .favorites: return String(localized: "Favorites", bundle: LanguageManager.bundle)
            }
        }
    }

    var lastReadSurahNumber: Int? {
        let val = defaults.integer(forKey: AppConstants.Keys.Quran.lastReadSurah)
        return val > 0 ? val : nil
    }

    var lastReadSurahName: String? {
        defaults.string(forKey: AppConstants.Keys.Quran.lastReadSurahName)
    }

    var lastReadAyah: Int {
        defaults.integer(forKey: AppConstants.Keys.Quran.lastReadAyah)
    }

    var filteredSurahs: [Surah] {
        var result = surahs

        if filterMode == .favorites {
            let favs = favoriteSurahNumbers
            result = result.filter { favs.contains($0.number) }
        }

        guard !searchText.isEmpty else { return result }
        let query = Self.normalized(searchText)
        guard !query.isEmpty else { return result }
        return result.filter { surah in
            Self.normalized(surah.englishName).contains(query) ||
            Self.normalized(surah.englishNameTranslation).contains(query) ||
            Self.normalized(surah.localizedTranslation).contains(query) ||
            Self.normalized(surah.name).contains(query) ||
            String(surah.number) == searchText.trimmingCharacters(in: .whitespaces)
        }
    }

    private static func normalized(_ text: String) -> String {
        var result = text
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .lowercased()
        result.removeAll { "-'’ ".contains($0) }

        var collapsed = ""
        var previous: Character?
        for char in result {
            if char != previous || !"aeiou".contains(char) {
                collapsed.append(char)
            }
            previous = char
        }
        return collapsed
    }

    var favoriteSurahNumbers: Set<Int> = []

    private func loadFavorites() {
        favoriteSurahNumbers = Set((defaults.array(forKey: AppConstants.Keys.Quran.favorites) as? [Int]) ?? [])
    }

    func loadSurahs() {
        guard surahs.isEmpty else { return }
        isLoading = true
        errorMessage = nil

        Task { @MainActor in
            do {
                surahs = try await service.fetchSurahs()
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoading = false
            loadFavorites()
        }
    }

    func toggleFavorite(surahNumber: Int) {
        var favs = (defaults.array(forKey: AppConstants.Keys.Quran.favorites) as? [Int]) ?? []
        if favs.contains(surahNumber) {
            favs.removeAll { $0 == surahNumber }
            favoriteSurahNumbers.remove(surahNumber)
        } else {
            favs.append(surahNumber)
            favoriteSurahNumbers.insert(surahNumber)
        }
        defaults.set(favs, forKey: AppConstants.Keys.Quran.favorites)
    }

    func isFavorite(surahNumber: Int) -> Bool {
        favoriteSurahNumbers.contains(surahNumber)
    }

    static func saveLastRead(surahNumber: Int, surahName: String, ayahNumber: Int) {
        let defaults = UserDefaults.standard
        defaults.set(surahNumber, forKey: AppConstants.Keys.Quran.lastReadSurah)
        defaults.set(surahName, forKey: AppConstants.Keys.Quran.lastReadSurahName)
        defaults.set(ayahNumber, forKey: AppConstants.Keys.Quran.lastReadAyah)
    }
}
