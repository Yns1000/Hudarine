import Foundation

struct ProphetStory: Codable, Identifiable, Hashable {
    // Accepte soit une chaîne simple (français), soit {fr, en, ar}
    struct LocalizedField: Codable, Hashable {
        let fr: String
        let en: String?
        let ar: String?

        init(from decoder: Decoder) throws {
            if let single = try? decoder.singleValueContainer().decode(String.self) {
                fr = single
                en = nil
                ar = nil
                return
            }
            let container = try decoder.container(keyedBy: CodingKeys.self)
            fr = try container.decode(String.self, forKey: .fr)
            en = try container.decodeIfPresent(String.self, forKey: .en)
            ar = try container.decodeIfPresent(String.self, forKey: .ar)
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(fr, forKey: .fr)
            try container.encodeIfPresent(en, forKey: .en)
            try container.encodeIfPresent(ar, forKey: .ar)
        }

        private enum CodingKeys: String, CodingKey {
            case fr, en, ar
        }

        var value: String {
            switch LanguageManager.current.resolvedCode {
            case "fr": return fr
            case "ar": return ar ?? fr
            default: return en ?? fr
            }
        }
    }

    struct VerseRange: Codable, Hashable {
        let surah: Int
        let from: Int
        let to: Int
    }

    struct HadithRef: Codable, Hashable {
        let collection: String
        let section: Int
        let number: Int
        let label: String
    }

    struct Chapter: Codable, Hashable {
        let title: LocalizedField
        let trame: LocalizedField
        let verses: [VerseRange]
        let hadiths: [HadithRef]?
    }

    let id: String
    let order: Int
    let name: String
    let arabicName: String
    let reviewed: Bool
    let chapters: [Chapter]

    var verseCount: Int {
        chapters.flatMap(\.verses).reduce(0) { $0 + ($1.to - $1.from + 1) }
    }
}

enum ProphetStoriesStore {
    static let storyIds = [
        "adam", "idris", "nuh", "hud", "salih", "ibrahim", "lut", "ismail", "ishaq",
        "yaqub", "yusuf", "ayyub", "shuayb", "musa", "harun", "dhulkifl", "dawud",
        "sulayman", "ilyas", "alyasa", "yunus", "zakariyya", "yahya", "isa", "muhammad"
    ]

    static func loadAll() -> [ProphetStory] {
        storyIds.compactMap { id in
            guard let url = Bundle.main.url(forResource: id, withExtension: "json"),
                  let data = try? Data(contentsOf: url),
                  let story = try? JSONDecoder().decode(ProphetStory.self, from: data)
            else { return nil }
            return story
        }
        .sorted { $0.order < $1.order }
    }
}
