import Foundation

struct TafsirSource: Identifiable, Hashable {
    let key: String
    let name: String
    let isArabic: Bool

    var id: String { key }

    static let all: [TafsirSource] = [
        TafsirSource(key: "ibn_kathir", name: "Ibn Kathir", isArabic: false),
        TafsirSource(key: "maarif", name: "Ma'arif al-Qur'an", isArabic: false),
        TafsirSource(key: "muyassar", name: "Muyassar", isArabic: true),
        TafsirSource(key: "ibn_kathir_ar", name: "ابن كثير", isArabic: true)
    ]
}

final class TafsirService {
    static let shared = TafsirService()
    private var cache: [String: String] = [:]

    private var cacheDirectory: URL? {
        guard let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else { return nil }
        let dir = base.appendingPathComponent("GharTextCache", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func diskURL(_ cacheKey: String) -> URL? {
        cacheDirectory?.appendingPathComponent("tafsir-\(cacheKey.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-")).txt")
    }

    private struct Response: Decodable {
        struct Payload: Decodable {
            struct Entry: Decodable {
                let text: String
            }
            let tafsir: Entry
        }
        let success: Bool
        let data: Payload
    }

    func fetch(source: String, surah: Int, ayah: Int) async throws -> String {
        let cacheKey = "\(source)/\(surah):\(ayah)"
        if let cached = cache[cacheKey] { return cached }
        if let diskURL = diskURL(cacheKey),
           let disk = try? String(contentsOf: diskURL, encoding: .utf8),
           !disk.isEmpty {
            cache[cacheKey] = disk
            return disk
        }
        guard let url = URL(string: "https://ummahapi.com/api/tafsir/\(source)/surah/\(surah)/ayah/\(ayah)") else {
            throw URLError(.badURL)
        }
        let text: String
        do {
            var request = URLRequest(url: url)
            request.timeoutInterval = 15
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                throw URLError(.badServerResponse)
            }
            text = try JSONDecoder().decode(Response.self, from: data).data.tafsir.text
        } catch {
            // UmmahAPI en panne : le miroir alghar.app stocke le tafsir groupé par sourate
            guard let mirror = URL(string: "https://alghar.app/api/tafsir/\(source)/surah-\(surah).json") else {
                throw error
            }
            var request = URLRequest(url: mirror)
            request.timeoutInterval = 20
            guard let (data, response) = try? await URLSession.shared.data(for: request),
                  let http = response as? HTTPURLResponse, http.statusCode == 200,
                  let bundle = try? JSONDecoder().decode([String: String].self, from: data),
                  let mirrored = bundle[String(ayah)] else {
                throw error
            }
            text = mirrored
        }
        cache[cacheKey] = text
        if let diskURL = diskURL(cacheKey) {
            try? text.write(to: diskURL, atomically: true, encoding: .utf8)
        }
        return text
    }
}
