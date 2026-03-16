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
        case .invalidURL: return "Invalid Nisab API URL."
        case .invalidResponse: return "Unexpected response from the server."
        case .apiError(let message): return "API error: \(message)"
        case .decodingFailed: return "Failed to decode Nisab data."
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

    enum NisabStandard: String, CaseIterable, Identifiable, Codable {
        case gold = "Gold"
        case silver = "Silver"
        var id: String { self.rawValue }
    }

    private let apiURL = "https://islamicapi.com/api/v1/zakat-nisab/?standard=common&currency=eur&unit=g&api_key=yRN7a22oPuUr8I10rfwAxiG45hQVlob1emGnPGmJyAehuLAU"

    private init() {}

    func fetchPrices() async {
        await MainActor.run {
            isLoading = true
            errorMessage = nil
        }

        do {
            let response = try await performRequest()

            await MainActor.run {
                goldPricePerGram = response.data.nisabThresholds.gold.unitPrice
                silverPricePerGram = response.data.nisabThresholds.silver.unitPrice
                nisabGold = response.data.nisabThresholds.gold.nisabAmount
                nisabSilver = response.data.nisabThresholds.silver.nisabAmount
                lastFetched = .now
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
