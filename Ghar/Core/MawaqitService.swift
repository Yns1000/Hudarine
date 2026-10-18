import Foundation

enum MawaqitError: LocalizedError {
    case invalidURL
    case networkError(Error)
    case parsingError
    case noDataFound
    case httpError(Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return String(localized: "Invalid mosque URL", bundle: LanguageManager.bundle)
        case .networkError(let error):
            return error.localizedDescription
        case .parsingError:
            return String(localized: "Could not parse prayer data", bundle: LanguageManager.bundle)
        case .noDataFound:
            return String(localized: "No prayer data found for this mosque", bundle: LanguageManager.bundle)
        case .httpError(let code):
            return "\(String(localized: "Server error", bundle: LanguageManager.bundle)) (\(code))"
        }
    }
}

actor MawaqitService {
    static let shared = MawaqitService()

    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 20
        session = URLSession(configuration: config)
    }

    func fetchPrayerTimes(slug: String) async throws -> MawaqitConfData {
        guard let encoded = slug.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "https://mawaqit.net/fr/\(encoded)") else {
            throw MawaqitError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue(
            "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15",
            forHTTPHeaderField: "User-Agent"
        )
        request.setValue("text/html", forHTTPHeaderField: "Accept")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw MawaqitError.networkError(error)
        }

        if let httpResponse = response as? HTTPURLResponse {
            guard (200...299).contains(httpResponse.statusCode) else {
                throw MawaqitError.httpError(httpResponse.statusCode)
            }
        }

        guard let html = String(data: data, encoding: .utf8) else {
            throw MawaqitError.parsingError
        }

        guard let jsonData = extractConfData(from: html) else {
            throw MawaqitError.noDataFound
        }

        return try await MainActor.run {
            try MawaqitConfData(from: jsonData)
        }
    }

    func searchMosques(lat: Double, lon: Double) async throws -> [MosqueSearchResult] {
        let urlString = "https://mawaqit.net/api/2.0/mosque/search?lat=\(lat)&lon=\(lon)"
        return try await performSearch(urlString: urlString)
    }

    func searchMosques(query: String) async throws -> [MosqueSearchResult] {
        guard let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            throw MawaqitError.invalidURL
        }
        let urlString = "https://mawaqit.net/api/2.0/mosque/search?word=\(encoded)"
        return try await performSearch(urlString: urlString)
    }

    private func extractConfData(from html: String) -> Data? {
        if let data = extractViaRegex(from: html) {
            return data
        }
        return extractViaBracketCounting(from: html)
    }

    private func extractViaRegex(from html: String) -> Data? {
        do {
            let pattern = #"(?:var|let)\s+confData\s*=\s*(\{.*?\})\s*;"#
            let regex = try NSRegularExpression(pattern: pattern, options: .dotMatchesLineSeparators)
            let nsRange = NSRange(html.startIndex..<html.endIndex, in: html)

            guard let match = regex.firstMatch(in: html, options: [], range: nsRange),
                  let captureRange = Range(match.range(at: 1), in: html) else {
                return nil
            }

            let jsonString = String(html[captureRange])
            return jsonString.data(using: .utf8)
        } catch {
            return nil
        }
    }

    private func extractViaBracketCounting(from html: String) -> Data? {
        guard let assignRange = html.range(of: "confData") else { return nil }
        let afterAssign = html[assignRange.upperBound...]
        guard let braceStart = afterAssign.firstIndex(of: "{") else { return nil }

        var depth = 0
        var inString = false
        var escaped = false
        var endIndex: String.Index?

        for i in html.indices[braceStart...] {
            let char = html[i]

            if escaped {
                escaped = false
                continue
            }

            if char == "\\" && inString {
                escaped = true
                continue
            }

            if char == "\"" {
                inString.toggle()
                continue
            }

            if !inString {
                if char == "{" { depth += 1 }
                else if char == "}" {
                    depth -= 1
                    if depth == 0 {
                        endIndex = i
                        break
                    }
                }
            }
        }

        guard let end = endIndex else { return nil }
        let jsonString = String(html[braceStart...end])
        return jsonString.data(using: .utf8)
    }

    private func performSearch(urlString: String) async throws -> [MosqueSearchResult] {
        guard let url = URL(string: urlString) else {
            throw MawaqitError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(
            "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15",
            forHTTPHeaderField: "User-Agent"
        )

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw MawaqitError.networkError(error)
        }

        if let httpResponse = response as? HTTPURLResponse {
            guard (200...299).contains(httpResponse.statusCode) else {
                throw MawaqitError.httpError(httpResponse.statusCode)
            }
        }

        do {
            return try JSONDecoder().decode([MosqueSearchResult].self, from: data)
        } catch {
            throw MawaqitError.parsingError
        }
    }
}
