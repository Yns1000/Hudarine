import Foundation

// Recherche globale plein-texte sur l'ensemble des recueils (~32 000 hadiths).
// Un index par langue est hébergé sur alghar.app (search-{lang}.min.json) : un seul
// téléchargement, mis en cache sur disque, puis recherche 100% locale et instantanée.
struct HadithSearchEntry: Decodable {
    let c: String     // id du recueil (bukhari, muslim, …)
    let s: Int        // numéro de section
    let n: Double     // numéro API (pour le scroll dans le lecteur)
    let k: Double     // numéro canonique (affichage)
    let t: String     // texte (traduction dans la langue de l'index)

    var displayNumber: String {
        LibraryHadith.format(k)
    }
}

@Observable
final class HadithSearchService {
    static let shared = HadithSearchService()

    enum State: Equatable {
        case idle
        case loading
        case ready
        case failed
    }

    private(set) var state: State = .idle
    private var entries: [HadithSearchEntry] = []
    private var normalizedText: [String] = []   // cache des textes normalisés, aligné sur entries
    private var loadedLanguage: String?

    private init() {}

    private var languageCode: String {
        switch LanguageManager.current.resolvedCode {
        case "fr": return "fra"
        case "ar": return "ara"
        default: return "eng"
        }
    }

    private var cacheURL: URL? {
        guard let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else { return nil }
        let dir = base.appendingPathComponent("GharTextCache", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("hadith-search-\(languageCode).json")
    }

    // Tashkîl arabe (voyelles) : retiré pour que "بِسْمِ" matche "بسم" dans l'index dévoyellé.
    private static let tashkil = try! NSRegularExpression(
        pattern: "[\\u0610-\\u061A\\u064B-\\u065F\\u0670\\u06D6-\\u06DC\\u06DF-\\u06E8\\u06EA-\\u06ED\\u0640]"
    )

    // Diacritiques latins, casse et tashkîl arabe retirés pour une recherche tolérante.
    static func normalize(_ text: String) -> String {
        let folded = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
        let range = NSRange(folded.startIndex..., in: folded)
        return tashkil.stringByReplacingMatches(in: folded, range: range, withTemplate: "")
    }

    func prepareIfNeeded() async {
        if loadedLanguage == languageCode, state == .ready { return }
        await load()
    }

    private func load() async {
        state = .loading
        let lang = languageCode

        // 1. Cache disque
        if let url = cacheURL, let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([HadithSearchEntry].self, from: data), !decoded.isEmpty {
            finish(decoded, lang: lang)
            return
        }

        // 2. Téléchargement depuis le miroir
        guard let remote = URL(string: "https://alghar.app/api/hadith/search-\(lang).min.json") else {
            state = .failed
            return
        }
        do {
            var request = URLRequest(url: remote)
            request.timeoutInterval = 60
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                throw URLError(.badServerResponse)
            }
            let decoded = try JSONDecoder().decode([HadithSearchEntry].self, from: data)
            if let url = cacheURL { try? data.write(to: url, options: .atomic) }
            finish(decoded, lang: lang)
        } catch {
            state = .failed
        }
    }

    private func finish(_ decoded: [HadithSearchEntry], lang: String) {
        entries = decoded
        normalizedText = decoded.map { Self.normalize($0.t) }
        loadedLanguage = lang
        state = .ready
    }

    // Recherche locale sur les entrées en mémoire (32k), débouncée côté vue.
    func results(for query: String, limit: Int = 200) -> [HadithSearchEntry] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return [] }
        let needle = Self.normalize(trimmed)
        let snapshot = entries
        let normalized = normalizedText
        var matches: [HadithSearchEntry] = []
        matches.reserveCapacity(limit)
        for i in snapshot.indices {
            if normalized[i].contains(needle) || snapshot[i].displayNumber.contains(trimmed) {
                matches.append(snapshot[i])
                if matches.count >= limit { break }
            }
        }
        return matches
    }
}
