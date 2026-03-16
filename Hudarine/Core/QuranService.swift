import Foundation

final class QuranService {
    static let shared = QuranService()
    private let baseURL = "https://api.alquran.cloud/v1"
    var cachedSurahs: [Surah] = []

    private init() {}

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
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                throw QuranError.serverError
            }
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

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw QuranError.serverError
        }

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

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw QuranError.serverError
        }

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
                arabicText: arabic.text,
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

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw QuranError.serverError
        }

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

        let (data, response) = try await URLSession.shared.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse,
              httpResponse.statusCode == 200 else {
            throw QuranError.serverError
        }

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
                arabicText: arabic.text,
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
    
    func audioFileURL(for surahNumber: Int, ayahNumber: Int) -> URL {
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
        case .invalidURL: return "Invalid API URL."
        case .serverError: return "Server returned an error."
        case .parsingError: return "Could not parse the response."
        }
    }
}
