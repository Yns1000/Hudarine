import Foundation

// Recherche plein-texte dans le Coran (6236 versets) : arabe dévoyellé + traduction.
// Index par langue hébergé sur alghar.app, téléchargé une fois puis recherche locale.
struct QuranSearchEntry: Decodable, Identifiable {
    let s: Int      // sourate
    let a: Int      // verset
    let ar: String  // texte arabe (sans tashkîl)
    let t: String   // traduction (ou arabe pour l'index ar)

    var id: String { "\(s):\(a)" }
}

@Observable
final class QuranSearchService {
    static let shared = QuranSearchService()

    enum State: Equatable { case idle, loading, ready, failed }

    private(set) var state: State = .idle
    private var entries: [QuranSearchEntry] = []
    private var normalized: [String] = []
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
        return dir.appendingPathComponent("quran-search-\(languageCode).json")
    }

    func prepareIfNeeded() async {
        if loadedLanguage == languageCode, state == .ready { return }
        await load()
    }

    private func load() async {
        state = .loading
        let lang = languageCode

        if let url = cacheURL, let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([QuranSearchEntry].self, from: data), !decoded.isEmpty {
            finish(decoded, lang: lang)
            return
        }

        guard let remote = URL(string: "https://alghar.app/api/quran/search-\(lang).min.json") else {
            state = .failed
            return
        }
        do {
            var request = URLRequest(url: remote)
            request.timeoutInterval = 30
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                throw URLError(.badServerResponse)
            }
            let decoded = try JSONDecoder().decode([QuranSearchEntry].self, from: data)
            if let url = cacheURL { try? data.write(to: url, options: .atomic) }
            finish(decoded, lang: lang)
        } catch {
            state = .failed
        }
    }

    private func finish(_ decoded: [QuranSearchEntry], lang: String) {
        entries = decoded
        // On indexe traduction + arabe pour trouver un verset par un mot dans l'une ou l'autre.
        normalized = decoded.map { HadithSearchService.normalize($0.t) + " " + HadithSearchService.normalize($0.ar) }
        loadedLanguage = lang
        state = .ready
    }

    func results(for query: String, limit: Int = 150) -> [QuranSearchEntry] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return [] }
        let needle = HadithSearchService.normalize(trimmed)
        let snapshot = entries
        let norm = normalized
        var matches: [QuranSearchEntry] = []
        matches.reserveCapacity(limit)
        for i in snapshot.indices {
            let ref = "\(snapshot[i].s):\(snapshot[i].a)"
            if norm[i].contains(needle) || ref.contains(trimmed) {
                matches.append(snapshot[i])
                if matches.count >= limit { break }
            }
        }
        return matches
    }
}
