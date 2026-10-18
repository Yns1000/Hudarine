import Foundation

struct LocalizedText: Codable, Hashable {
    let fr: String
    let en: String
    let ar: String

    var value: String {
        switch LanguageManager.current.resolvedCode {
        case "ar": return ar
        case "fr": return fr
        default: return en
        }
    }
}

struct PracticalGuide: Codable, Identifiable, Hashable {
    struct Step: Codable, Hashable {
        let title: LocalizedText
        let text: LocalizedText
        let verses: [ProphetStory.VerseRange]
        let hadiths: [ProphetStory.HadithRef]?
    }

    let id: String
    let order: Int
    let name: LocalizedText
    let arabicName: String
    let icon: String
    let systemIcon: Bool
    let reviewed: Bool
    let steps: [Step]
}

enum PracticalGuidesStore {
    static let guideIds = ["wudu", "ghusl", "tayammum", "salat"]

    static func loadAll() -> [PracticalGuide] {
        guideIds.compactMap { id in
            guard let url = Bundle.main.url(forResource: id, withExtension: "json"),
                  let data = try? Data(contentsOf: url),
                  let guide = try? JSONDecoder().decode(PracticalGuide.self, from: data)
            else { return nil }
            return guide
        }
        .sorted { $0.order < $1.order }
    }
}
