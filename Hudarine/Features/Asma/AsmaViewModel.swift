import Foundation
import SwiftUI

@Observable
final class AsmaViewModel {
    var names: [AsmaName] = []
    var searchText: String = ""

    private var memorizedIds: Set<Int> {
        didSet { saveMemorizedIds() }
    }

    var filteredNames: [AsmaName] {
        guard !searchText.isEmpty else { return names }
        let query = searchText.lowercased()
        return names.filter {
            $0.transliteration.lowercased().contains(query) ||
            $0.en.meaning.lowercased().contains(query) ||
            $0.name.contains(query) ||
            "\($0.number)".contains(query)
        }
    }

    var memorizedCount: Int { memorizedIds.count }

    var memorizationProgress: Double {
        guard !names.isEmpty else { return 0 }
        return Double(memorizedIds.count) / Double(names.count)
    }

    init() {
        memorizedIds = Self.loadMemorizedIds()
        loadNames()
    }

    func toggleMemorized(id: Int) {
        if memorizedIds.contains(id) {
            memorizedIds.remove(id)
        } else {
            memorizedIds.insert(id)
        }
    }

    func isMemorized(id: Int) -> Bool {
        memorizedIds.contains(id)
    }

    func playAudio(for name: AsmaName) {
        AsmaAudioPlayer.shared.toggle(fileName: name.audioFile, number: name.number)
    }

    private func loadNames() {
        guard let url = Bundle.main.url(forResource: "asma_al_husna", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([AsmaName].self, from: data) else { return }
        names = decoded
    }

    private static let memorizedKey = "memorizedAsmaIds"

    private static func loadMemorizedIds() -> Set<Int> {
        guard let data = UserDefaults.standard.data(forKey: memorizedKey),
              let ids = try? JSONDecoder().decode(Set<Int>.self, from: data) else { return [] }
        return ids
    }

    private func saveMemorizedIds() {
        guard let data = try? JSONEncoder().encode(memorizedIds) else { return }
        UserDefaults.standard.set(data, forKey: Self.memorizedKey)
    }
}
