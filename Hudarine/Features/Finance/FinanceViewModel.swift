import Foundation
import SwiftData
import SwiftUI

@Observable
final class FinanceViewModel {
    var entries: [FinanceEntry] = []
    var metalService = MetalPriceService.shared
    var isLoaded = false
    var selectedNisabStandard: MetalPriceService.NisabStandard = .gold
    var fitrMembers: Int = 1

    let authorizedCharities: [CharityProject] = [
        CharityProject(
            name: "Action Humanity",
            description: "Aide aux personnes sans domicile fixe à Lille et soutien à un orphelinat à Fès.",
            instagramURL: "https://www.instagram.com/action_humanity_/",
            donationURL: "https://linktr.ee/actionhumanity?utm_source=ig&utm_medium=social&utm_content=link_in_bio&fbclid=PAZXh0bgNhZW0CMTEAc3J0YwZhcHBfaWQMMjU2MjgxMDQwNTU4AAGnMnDA_Tz-IAKGQNyWjHivG04hL8liGdF_1KWK3PS4L6KeyCRv2PgXf31s4sM_aem_E5Q1bh5BP4kLht6oBLe3og",
            themeColorHex: "55A6D0"
        )
    ]

    var currency: String {
        Locale.current.currencySymbol ?? "€"
    }

    private var modelContext: ModelContext?

    func setup(modelContext: ModelContext) {
        guard !isLoaded else { return }
        self.modelContext = modelContext
        
        @AppStorage("nisabStandardRaw") var savedStandardRaw = MetalPriceService.NisabStandard.gold.rawValue
        if let std = MetalPriceService.NisabStandard(rawValue: savedStandardRaw) {
            self.selectedNisabStandard = std
        }

        loadEntries()
        isLoaded = true

        Task {
            await metalService.fetchPrices()
        }
    }

    func saveNisabStandard(_ standard: MetalPriceService.NisabStandard) {
        selectedNisabStandard = standard
        @AppStorage("nisabStandardRaw") var savedStandardRaw = standard.rawValue
        savedStandardRaw = standard.rawValue
    }

    private func loadEntries() {
        guard let context = modelContext else { return }
        let descriptor = FetchDescriptor<FinanceEntry>(
            sortBy: [SortDescriptor(\.typeRaw)]
        )
        let existing = (try? context.fetch(descriptor)) ?? []

        if existing.isEmpty {
            for assetType in AssetType.allCases {
                let entry = FinanceEntry(type: assetType)
                context.insert(entry)
                entries.append(entry)
            }
            try? context.save()
        } else {
            entries = existing

            let existingTypes = Set(existing.map { $0.type })
            for assetType in AssetType.allCases where !existingTypes.contains(assetType) {
                let entry = FinanceEntry(type: assetType)
                context.insert(entry)
                entries.append(entry)
            }
            try? context.save()
        }
    }

    func entry(for type: AssetType) -> FinanceEntry? {
        entries.first { $0.type == type }
    }

    func updateAmount(for type: AssetType, amount: Double) {
        guard let entry = entry(for: type) else { return }
        entry.amount = amount
        entry.lastUpdated = .now
        try? modelContext?.save()
    }

    func valueInCurrency(for asset: FinanceEntry) -> Double {
        if asset.type == .gold {
            return asset.amount * metalService.goldPricePerGram
        } else if asset.type == .silver {
            return asset.amount * metalService.silverPricePerGram
        } else {
            return asset.amount
        }
    }

    var totalAssets: Double {
        entries
            .filter { $0.type != .debt }
            .reduce(0) { $0 + valueInCurrency(for: $1) }
    }

    var totalDebts: Double {
        entries
            .filter { $0.type == .debt }
            .reduce(0) { $0 + valueInCurrency(for: $1) }
    }

    var netWealth: Double {
        totalAssets - totalDebts
    }

    var nisabThreshold: Double {
        metalService.threshold(for: selectedNisabStandard)
    }

    var isAboveNisab: Bool {
        netWealth >= nisabThreshold && nisabThreshold > 0
    }

    var zakatDue: Double {
        guard isAboveNisab else { return 0 }
        return netWealth * 0.025
    }

    var zakatMonthly: Double {
        zakatDue / 12
    }

    var fitrPerPerson: Double {
        7.0
    }

    var fitrTotal: Double {
        fitrPerPerson * Double(fitrMembers)
    }

    func refreshPrices() {
        Task {
            await metalService.fetchPrices()
        }
    }
}
