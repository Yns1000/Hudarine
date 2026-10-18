import Foundation

@Observable
final class HadithLibraryService {
    static let shared = HadithLibraryService()

    private let baseURL = "https://cdn.jsdelivr.net/gh/fawazahmed0/hadith-api@1"
    private var sectionsCache: [String: [HadithSectionInfo]] = [:]

    private init() {
        // Purge des caches "merged2" : ils ne portent pas le numéro canonique
        // (la numérotation API de Sahih Muslim ne correspond pas aux recueils).
        if let dir = cacheDirectory,
           let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) {
            for file in files where file.lastPathComponent.hasPrefix("merged2-") {
                try? FileManager.default.removeItem(at: file)
            }
        }
    }

    var translationPrefix: String {
        LanguageManager.current.resolvedCode == "fr" ? "fra" : "eng"
    }

    private var cacheDirectory: URL? {
        guard let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return nil
        }
        let directory = documents.appendingPathComponent("HadithCache", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private func cacheFile(_ name: String) -> URL? {
        cacheDirectory?.appendingPathComponent(name)
    }

    func sections(for collection: HadithCollection) async throws -> [HadithSectionInfo] {
        if let cached = sectionsCache[collection.id] {
            return cached
        }

        let info = try await loadInfo()
        guard let book = info[collection.id] else {
            throw URLError(.resourceUnavailable)
        }

        let result = book.metadata.sections
            .compactMap { key, name -> HadithSectionInfo? in
                guard let number = Int(key), number > 0, !name.isEmpty else { return nil }
                let details = book.metadata.sectionDetails[key]
                return HadithSectionInfo(
                    number: number,
                    name: name,
                    firstNumber: Int(details?.first?.value ?? 0),
                    lastNumber: Int(details?.last?.value ?? 0)
                )
            }
            .sorted { $0.number < $1.number }

        sectionsCache[collection.id] = result
        return result
    }

    func isSectionDownloaded(collection: HadithCollection, section: Int) -> Bool {
        guard let url = cacheFile("merged3-\(translationPrefix)-\(collection.id)-\(section).json") else { return false }
        return FileManager.default.fileExists(atPath: url.path)
    }

    private func sanitized(_ text: String) -> String {
        text
            .replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "\\s{2,}", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func hadiths(collection: HadithCollection, section: Int) async throws -> [LibraryHadith] {
        let mergedName = "merged3-\(translationPrefix)-\(collection.id)-\(section).json"

        if let url = cacheFile(mergedName),
           let data = try? Data(contentsOf: url),
           let cached = try? JSONDecoder().decode([LibraryHadith].self, from: data),
           !cached.isEmpty {
            return cached
        }

        async let arabicRaw = fetchSection(edition: "ara-\(collection.id)", section: section)
        async let translationRaw = fetchSection(edition: "\(translationPrefix)-\(collection.id)", section: section)

        let (arabic, translation) = try await (arabicRaw, translationRaw)

        let translationByNumber = Dictionary(
            translation.hadiths.map { ($0.hadithnumber.value, $0) },
            uniquingKeysWith: { first, _ in first }
        )

        let merged: [LibraryHadith] = arabic.hadiths.compactMap { entry in
            let number = entry.hadithnumber.value
            guard let counterpart = translationByNumber[number] else { return nil }
            let grades = (counterpart.grades ?? entry.grades ?? [])
                .compactMap(\.grade)
                .filter { !$0.isEmpty }
            return LibraryHadith(
                number: number,
                canonical: (entry.arabicnumber ?? counterpart.arabicnumber)?.value,
                arabicText: sanitized(entry.text),
                translationText: sanitized(counterpart.text),
                grades: Array(Set(grades)).sorted()
            )
        }
        .sorted { $0.number < $1.number }

        guard !merged.isEmpty else {
            throw URLError(.cannotParseResponse)
        }

        if let url = cacheFile(mergedName),
           let data = try? JSONEncoder().encode(merged) {
            try? data.write(to: url, options: .atomic)
        }

        return merged
    }

    private func fetchSection(edition: String, section: Int) async throws -> RawHadithSection {
        guard let url = URL(string: "\(baseURL)/editions/\(edition)/sections/\(section).min.json") else {
            throw URLError(.badURL)
        }
        let data = try await APIMirror.data(primary: url, mirrorPath: "hadith/editions/\(edition)/sections/\(section).min.json")
        return try JSONDecoder().decode(RawHadithSection.self, from: data)
    }

    private struct BookInfo: Decodable {
        struct Metadata: Decodable {
            let sections: [String: String]
            let sectionDetails: [String: SectionDetail]

            enum CodingKeys: String, CodingKey {
                case sections
                case sectionDetails = "section_details"
            }
        }

        struct SectionDetail: Decodable {
            let first: FlexibleNumber?
            let last: FlexibleNumber?

            enum CodingKeys: String, CodingKey {
                case first = "hadithnumber_first"
                case last = "hadithnumber_last"
            }
        }

        let metadata: Metadata
    }

    private func loadInfo() async throws -> [String: BookInfo] {
        if let url = cacheFile("info.json"),
           let data = try? Data(contentsOf: url),
           let cached = try? JSONDecoder().decode([String: BookInfo].self, from: data) {
            return cached
        }

        guard let url = URL(string: "\(baseURL)/info.min.json") else {
            throw URLError(.badURL)
        }
        let data = try await APIMirror.data(primary: url, mirrorPath: "hadith/info.min.json")
        let decoded = try JSONDecoder().decode([String: BookInfo].self, from: data)

        if let cachePath = cacheFile("info.json") {
            try? data.write(to: cachePath, options: .atomic)
        }
        return decoded
    }
}
