import Foundation

struct UmmahDuaCategory: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let description: String
    let count: Int
}

struct UmmahDua: Codable, Identifiable, Hashable {
    let id: Int
    let category: String
    let title: String
    let arabic: String
    let transliteration: String
    let translation: String
    let source: String
    let repeatCount: Int?

    enum CodingKeys: String, CodingKey {
        case id, category, title, arabic, transliteration, translation, source
        case repeatCount = "repeat"
    }
}

final class UmmahAPIService {
    static let shared = UmmahAPIService()

    private let baseURL = "https://ummahapi.com/api"
    private let apiKey = "umh_2a4125c9b51b85fea30f4e583cd2fb0371236b2a"
    private let favoritesKey = "dua_favorite_items"

    private init() {}

    private var cacheDirectory: URL? {
        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return nil
        }
        let directory = documents.appendingPathComponent("DuaCache", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private func cacheFile(_ name: String) -> URL? {
        cacheDirectory?.appendingPathComponent(name)
    }

    private func request(_ path: String) async throws -> Data {
        guard let url = URL(string: "\(baseURL)\(path)") else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return data
    }

    private struct CategoriesResponse: Codable {
        struct Payload: Codable {
            let categories: [UmmahDuaCategory]
        }
        let data: Payload
    }

    private struct CategoryDuasResponse: Codable {
        struct Payload: Codable {
            let duas: [UmmahDua]
        }
        let data: Payload
    }

    private struct SearchResponse: Codable {
        struct Payload: Codable {
            let results: [UmmahDua]
        }
        let data: Payload
    }

    func categories() async throws -> [UmmahDuaCategory] {
        if let url = cacheFile("categories.json"),
           let data = try? Data(contentsOf: url),
           let cached = try? JSONDecoder().decode([UmmahDuaCategory].self, from: data),
           !cached.isEmpty {
            return cached
        }

        let data = try await request("/duas/categories")
        let decoded = try JSONDecoder().decode(CategoriesResponse.self, from: data).data.categories

        if let url = cacheFile("categories.json"),
           let encoded = try? JSONEncoder().encode(decoded) {
            try? encoded.write(to: url, options: .atomic)
        }
        return decoded
    }

    func duas(category: String) async throws -> [UmmahDua] {
        let cacheName = "category-\(category).json"

        if let url = cacheFile(cacheName),
           let data = try? Data(contentsOf: url),
           let cached = try? JSONDecoder().decode([UmmahDua].self, from: data),
           !cached.isEmpty {
            return cached
        }

        let data = try await request("/duas/category/\(category)")
        let decoded = try JSONDecoder().decode(CategoryDuasResponse.self, from: data).data.duas

        if let url = cacheFile(cacheName),
           let encoded = try? JSONEncoder().encode(decoded) {
            try? encoded.write(to: url, options: .atomic)
        }
        return decoded
    }

    func search(_ query: String) async throws -> [UmmahDua] {
        guard let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            return []
        }
        let data = try await request("/duas/search?q=\(encoded)")
        return try JSONDecoder().decode(SearchResponse.self, from: data).data.results
    }

    func favoriteDuas() -> [UmmahDua] {
        guard let data = UserDefaults.standard.data(forKey: favoritesKey),
              let favorites = try? JSONDecoder().decode([UmmahDua].self, from: data) else {
            return []
        }
        return favorites
    }

    func isFavorite(_ dua: UmmahDua) -> Bool {
        favoriteDuas().contains(where: { $0.id == dua.id })
    }

    func toggleFavorite(_ dua: UmmahDua) {
        var favorites = favoriteDuas()
        if let index = favorites.firstIndex(where: { $0.id == dua.id }) {
            favorites.remove(at: index)
        } else {
            favorites.append(dua)
        }
        if let data = try? JSONEncoder().encode(favorites) {
            UserDefaults.standard.set(data, forKey: favoritesKey)
        }
    }
}
