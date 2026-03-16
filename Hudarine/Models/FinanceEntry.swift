import Foundation
import SwiftData

enum AssetType: String, Codable, CaseIterable, Identifiable {
    case cash
    case gold
    case silver
    case crypto
    case stocks
    case debt

    var id: String { rawValue }

    var label: String {
        switch self {
        case .cash: return "Cash & Savings"
        case .gold: return "Gold"
        case .silver: return "Silver"
        case .crypto: return "Cryptocurrency"
        case .stocks: return "Stocks & Investments"
        case .debt: return "Debts Owed"
        }
    }

    var icon: String {
        switch self {
        case .cash: return "banknote.fill"
        case .gold: return "circle.fill"
        case .silver: return "circle.inset.filled"
        case .crypto: return "bitcoinsign.circle.fill"
        case .stocks: return "chart.line.uptrend.xyaxis"
        case .debt: return "arrow.down.circle.fill"
        }
    }

    var tintColor: String {
        switch self {
        case .cash: return "43936C"
        case .gold: return "E4B981"
        case .silver: return "A3B3A8"
        case .crypto: return "F7931A"
        case .stocks: return "347259"
        case .debt: return "D15B5B"
        }
    }
}

@Model
final class FinanceEntry {
    var id: UUID
    var typeRaw: String
    var amount: Double
    var currency: String
    var lastUpdated: Date

    var type: AssetType {
        get { AssetType(rawValue: typeRaw) ?? .cash }
        set { typeRaw = newValue.rawValue }
    }

    init(
        type: AssetType,
        amount: Double = 0,
        currency: String = "€",
        lastUpdated: Date = .now
    ) {
        self.id = UUID()
        self.typeRaw = type.rawValue
        self.amount = amount
        self.currency = currency
        self.lastUpdated = lastUpdated
    }
}
