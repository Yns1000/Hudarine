import Foundation

struct NisabAPIResponse: Codable {
    let code: Int
    let status: String
    let data: NisabAPIData
}

struct NisabAPIData: Codable {
    let nisabThresholds: NisabThresholds
    let zakatRate: String

    enum CodingKeys: String, CodingKey {
        case nisabThresholds = "nisab_thresholds"
        case zakatRate = "zakat_rate"
    }
}

struct NisabThresholds: Codable {
    let gold: NisabMetal
    let silver: NisabMetal
}

struct NisabMetal: Codable {
    let weight: Double
    let unitPrice: Double
    let nisabAmount: Double

    enum CodingKeys: String, CodingKey {
        case weight
        case unitPrice = "unit_price"
        case nisabAmount = "nisab_amount"
    }
}

enum NisabServiceError: LocalizedError {
    case invalidURL
    case invalidResponse
    case apiError(String)
    case decodingFailed

    var errorDescription: String? {
        switch self {
        case .invalidURL: return String(localized: "Invalid Nisab API URL.", bundle: LanguageManager.bundle)
        case .invalidResponse: return String(localized: "Unexpected response from the server.", bundle: LanguageManager.bundle)
        case .apiError(let message): return "API error: \(message)"
        case .decodingFailed: return String(localized: "Failed to decode Nisab data.", bundle: LanguageManager.bundle)
        }
    }
}

@Observable
final class MetalPriceService {
    static let shared = MetalPriceService()

    var goldPricePerGram: Double = 0
    var silverPricePerGram: Double = 0
    var nisabGold: Double = 0
    var nisabSilver: Double = 0
    var isLoading = false
    var lastFetched: Date?
    var errorMessage: String?

    var hasPrices: Bool {
        goldPricePerGram > 0 && silverPricePerGram > 0
    }

    enum NisabStandard: String, CaseIterable, Identifiable, Codable {
        case gold = "Gold"
        case silver = "Silver"
        var id: String { self.rawValue }
    }

    private let apiURL = "https://islamicapi.com/api/v1/zakat-nisab/?standard=common&currency=eur&unit=g&api_key=yRN7a22oPuUr8I10rfwAxiG45hQVlob1emGnPGmJyAehuLAU"

    private let defaults = UserDefaults.standard
    private enum StoreKey {
        static let gold = "metal_goldPricePerGram"
        static let silver = "metal_silverPricePerGram"
        static let nisabGold = "metal_nisabGold"
        static let nisabSilver = "metal_nisabSilver"
        static let fetchedAt = "metal_lastFetched"
    }

    private init() {
        goldPricePerGram = defaults.double(forKey: StoreKey.gold)
        silverPricePerGram = defaults.double(forKey: StoreKey.silver)
        nisabGold = defaults.double(forKey: StoreKey.nisabGold)
        nisabSilver = defaults.double(forKey: StoreKey.nisabSilver)
        lastFetched = defaults.object(forKey: StoreKey.fetchedAt) as? Date
    }

    private func persist() {
        defaults.set(goldPricePerGram, forKey: StoreKey.gold)
        defaults.set(silverPricePerGram, forKey: StoreKey.silver)
        defaults.set(nisabGold, forKey: StoreKey.nisabGold)
        defaults.set(nisabSilver, forKey: StoreKey.nisabSilver)
        defaults.set(lastFetched, forKey: StoreKey.fetchedAt)
    }

    func fetchPrices() async {
        await MainActor.run {
            isLoading = true
            errorMessage = nil
        }

        do {
            let response = try await performRequest()

            await MainActor.run {
                let gold = response.data.nisabThresholds.gold
                let silver = response.data.nisabThresholds.silver
                if gold.unitPrice > 0 && silver.unitPrice > 0 {
                    goldPricePerGram = gold.unitPrice
                    silverPricePerGram = silver.unitPrice
                    nisabGold = gold.nisabAmount
                    nisabSilver = silver.nisabAmount
                    lastFetched = .now
                    persist()
                }
                isLoading = false
            }
        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
                isLoading = false
            }
        }
    }

    func threshold(for standard: NisabStandard) -> Double {
        switch standard {
        case .gold: return nisabGold
        case .silver: return nisabSilver
        }
    }

    private func performRequest() async throws -> NisabAPIResponse {
        guard let url = URL(string: apiURL) else {
            throw NisabServiceError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw NisabServiceError.invalidResponse
        }

        do {
            let decoded = try JSONDecoder().decode(NisabAPIResponse.self, from: data)
            guard decoded.status == "success" else {
                throw NisabServiceError.apiError(decoded.status)
            }
            return decoded
        } catch {
            throw NisabServiceError.decodingFailed
        }
    }
}
