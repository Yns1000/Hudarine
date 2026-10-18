import Foundation

final class QuranService {
    static let shared = QuranService()
    private let baseURL = "https://api.alquran.cloud/v1"
    var cachedSurahs: [Surah] = []

    private init() {}

    // L'edition Uthmani prefixe la Basmala au 1er verset de chaque sourate.
    // Sauf Al-Fatiha (ou la Basmala EST le verset 1), on la retire du verset 1 pour
    // qu'il corresponde a sa traduction ; la Basmala reste affichee en en-tete de sourate.
    // No-op sur les editions qui ne la prefixent pas (tajweed).
    static func stripLeadingBasmala(_ text: String, surah: Int, ayah: Int) -> String {
        guard ayah == 1, surah != 1 else { return text }
        let tokens = text.replacingOccurrences(of: "\u{FEFF}", with: "")
            .split(separator: " ", omittingEmptySubsequences: true)
        guard tokens.count > 4 else { return text }
        func norm(_ s: Substring) -> String {
            var t = String(s.unicodeScalars.filter { u in
                !((0x064B...0x065F).contains(u.value) || u.value == 0x0670 || (0x06D6...0x06ED).contains(u.value))
            })
            for a in ["ٱ", "أ", "إ", "آ"] { t = t.replacingOccurrences(of: a, with: "ا") }
            return t
        }
        let firstFour = tokens.prefix(4).map(norm).joined(separator: " ")
        guard firstFour == "بسم الله الرحمن الرحيم" else { return text }
        return tokens.dropFirst(4).joined(separator: " ")
    }

    func fetchSurahs() async throws -> [Surah] {
        if !cachedSurahs.isEmpty {
            return cachedSurahs
        }
        
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let cacheURL = docs.appendingPathComponent("surah_list.json")
        
        guard let url = URL(string: "\(baseURL)/surah") else {
            throw QuranError.invalidURL
        }

        do {
            let data = try await APIMirror.data(primary: url, mirrorPath: "quran/surah.json")
            try data.write(to: cacheURL, options: .atomic)
            let decoded = try JSONDecoder().decode(SurahListResponse.self, from: data)
            cachedSurahs = decoded.data
            return decoded.data
        } catch {
            if let data = try? Data(contentsOf: cacheURL),
               let decoded = try? JSONDecoder().decode(SurahListResponse.self, from: data) {
                cachedSurahs = decoded.data
                return decoded.data
            }
            throw error
        }
    }

    func fetchSurahDetail(surahNumber: Int) async throws -> SurahDetailResponse {
        let editions = "quran-uthmani,ar.alafasy,en.sahih"
        guard let url = URL(string: "\(baseURL)/surah/\(surahNumber)/editions/\(editions)") else {
            throw QuranError.invalidURL
        }

        let data = try await APIMirror.data(primary: url, mirrorPath: "quran/surah/\(surahNumber)/\(editions).json")

        return try JSONDecoder().decode(SurahDetailResponse.self, from: data)
    }

    func fetchSurahDetails(
        surahNumber: Int,
        translationId: String = "en.sahih",
        reciterId: String = "ar.alafasy",
        useTajweed: Bool = true
    ) async throws -> [AyahViewData] {
        let arabicEdition = useTajweed ? "quran-tajweed" : "quran-uthmani"
        let editions = "\(arabicEdition),\(translationId),\(reciterId)"
        guard let url = URL(string: "\(baseURL)/surah/\(surahNumber)/editions/\(editions)") else {
            throw QuranError.invalidURL
        }

        let data = try await APIMirror.data(primary: url, mirrorPath: "quran/surah/\(surahNumber)/\(editions).json")

        let decoded = try JSONDecoder().decode(SurahDetailResponse.self, from: data)

        guard decoded.data.count >= 3 else {
            throw QuranError.parsingError
        }

        let arabicAyahs = decoded.data[0].ayahs
        let frenchAyahs = decoded.data[1].ayahs
        let audioAyahs = decoded.data[2].ayahs

        var result: [AyahViewData] = []
        for i in 0..<arabicAyahs.count {
            let arabic = arabicAyahs[i]
            let french = i < frenchAyahs.count ? frenchAyahs[i] : nil
            let audio = i < audioAyahs.count ? audioAyahs[i] : nil

            result.append(AyahViewData(
                numberInSurah: arabic.numberInSurah,
                arabicText: Self.stripLeadingBasmala(arabic.text, surah: surahNumber, ayah: arabic.numberInSurah),
                translationText: french?.text ?? "",
                audioUrl: audio?.audio ?? ""
            ))
        }

        return result
    }

    func fetchAvailableEditions(format: String, type: String) async throws -> [QuranEdition] {
        guard let url = URL(string: "\(baseURL)/edition?format=\(format)&type=\(type)") else {
            throw QuranError.invalidURL
        }

        let data = try await APIMirror.data(primary: url, mirrorPath: "quran/edition-\(format)-\(type).json")

        return try JSONDecoder().decode(EditionListResponse.self, from: data).data
    }

    func downloadAndSaveSurah(
        surahNumber: Int,
        translationId: String = "en.sahih",
        reciterId: String = "ar.alafasy",
        useTajweed: Bool = true,
        progressHandler: ((Double) -> Void)? = nil
    ) async throws {
        let arabicEdition = useTajweed ? "quran-tajweed" : "quran-uthmani"
        let editions = "\(arabicEdition),\(translationId),\(reciterId)"
        guard let url = URL(string: "\(baseURL)/surah/\(surahNumber)/editions/\(editions)") else {
            throw QuranError.invalidURL
        }

        let data = try await APIMirror.data(primary: url, mirrorPath: "quran/surah/\(surahNumber)/\(editions).json")

        let fileURL = cacheFileURL(for: surahNumber)
        try data.write(to: fileURL, options: .atomic)
        
        let decoded = try JSONDecoder().decode(SurahDetailResponse.self, from: data)
        guard decoded.data.count >= 3 else { throw QuranError.parsingError }
        
        let audioAyahs = decoded.data[2].ayahs
        let total = Double(audioAyahs.count)
        var completed = 0.0
        
        try await withThrowingTaskGroup(of: Void.self) { group in
            for ayah in audioAyahs {
                guard let audioUrlStr = ayah.audio, let audioUrl = URL(string: audioUrlStr) else {
                    completed += 1
                    progressHandler?(completed / total)
                    continue
                }
                group.addTask {
                    let mp3URL = self.audioFileURL(for: surahNumber, ayahNumber: ayah.numberInSurah)
                    if !FileManager.default.fileExists(atPath: mp3URL.path) {
                        if let (audioData, _) = try? await URLSession.shared.data(from: audioUrl) {
                            try? audioData.write(to: mp3URL, options: .atomic)
                        } else if let mirror = AudioMirror.mirrorURL(for: audioUrl),
                                  let (audioData, _) = try? await URLSession.shared.data(from: mirror) {
                            try? audioData.write(to: mp3URL, options: .atomic)
                        }
                    }
                }
            }
            
            for try await _ in group {
                completed += 1
                progressHandler?(completed / total)
            }
        }
    }

    func loadCachedSurah(surahNumber: Int) -> [AyahViewData]? {
        let fileURL = cacheFileURL(for: surahNumber)
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode(SurahDetailResponse.self, from: data),
              decoded.data.count >= 3 else { return nil }

        let arabicAyahs = decoded.data[0].ayahs
        let frenchAyahs = decoded.data[1].ayahs
        let audioAyahs = decoded.data[2].ayahs

        var result: [AyahViewData] = []
        for i in 0..<arabicAyahs.count {
            let arabic = arabicAyahs[i]
            let french = i < frenchAyahs.count ? frenchAyahs[i] : nil
            let audio = i < audioAyahs.count ? audioAyahs[i] : nil
            result.append(AyahViewData(
                numberInSurah: arabic.numberInSurah,
                arabicText: Self.stripLeadingBasmala(arabic.text, surah: surahNumber, ayah: arabic.numberInSurah),
                translationText: french?.text ?? "",
                audioUrl: audio?.audio ?? ""
            ))
        }
        return result
    }

    func isSurahCached(surahNumber: Int) -> Bool {
        FileManager.default.fileExists(atPath: cacheFileURL(for: surahNumber).path)
    }
    
    func deleteCachedSurah(surahNumber: Int) {
        let fileManager = FileManager.default
        let jsonURL = cacheFileURL(for: surahNumber)
        try? fileManager.removeItem(at: jsonURL)
        
        let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        if let files = try? fileManager.contentsOfDirectory(at: docs, includingPropertiesForKeys: nil) {
            let prefix = "surah_\(surahNumber)_ayah_"
            for file in files where file.lastPathComponent.hasPrefix(prefix) && file.pathExtension == "mp3" {
                try? fileManager.removeItem(at: file)
            }
        }
    }

    private func cacheFileURL(for surahNumber: Int) -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("surah_\(surahNumber).json")
    }
    
    nonisolated func audioFileURL(for surahNumber: Int, ayahNumber: Int) -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("surah_\(surahNumber)_ayah_\(ayahNumber).mp3")
    }
}
enum QuranError: LocalizedError {
    case invalidURL
    case serverError
    case parsingError

    var errorDescription: String? {
        switch self {
        case .invalidURL: return String(localized: "Invalid API URL.", bundle: LanguageManager.bundle)
        case .serverError: return String(localized: "Server returned an error.", bundle: LanguageManager.bundle)
        case .parsingError: return String(localized: "Could not parse the response.", bundle: LanguageManager.bundle)
        }
    }
}
