import Foundation

// Miroir statique des API de contenu, hébergé sur alghar.app/api (Cloudflare Pages).
// Si l'API primaire échoue (panne, timeout, statut non-200), on retente chez nous.
// Le contenu est immuable (Coran, hadiths), le miroir n'a donc pas besoin de se rafraîchir.
enum APIMirror {
    static let base = "https://alghar.app/api"

    static func data(primary: URL, mirrorPath: String) async throws -> Data {
        do {
            var request = URLRequest(url: primary)
            request.timeoutInterval = 12
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                throw URLError(.badServerResponse)
            }
            return data
        } catch {
            guard let mirror = URL(string: "\(base)/\(mirrorPath)") else { throw error }
            var request = URLRequest(url: mirror)
            request.timeoutInterval = 20
            guard let (data, response) = try? await URLSession.shared.data(for: request),
                  let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                throw error
            }
            return data
        }
    }
}
