import Foundation

final class HadithService {
    static let shared = HadithService()

    private init() {}
}

struct DailyLibraryHadith {
    let collection: HadithCollection
    let sectionNumber: Int
    let hadith: LibraryHadith
}

extension HadithService {
    func dailyLibraryHadith() async -> DailyLibraryHadith? {
        if let assigned = await HadithNotificationManager.shared.currentDailyHadith() {
            return assigned
        }
        return await legacyDailyLibraryHadith()
    }

    private func legacyDailyLibraryHadith() async -> DailyLibraryHadith? {
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        let collections = HadithCollection.all.filter { $0.id == "nawawi" || $0.id == "qudsi" }
        guard !collections.isEmpty else { return nil }

        let collection = collections[dayOfYear % collections.count]
        guard let hadiths = try? await HadithLibraryService.shared.hadiths(
            collection: collection,
            section: 1
        ), !hadiths.isEmpty else { return nil }

        let shortest = hadiths
            .filter { $0.translationText.count < 320 }
            .sorted { $0.translationText.count < $1.translationText.count }
            .prefix(15)
            .sorted { $0.number < $1.number }

        let pool = Array(shortest)
        guard !pool.isEmpty else { return nil }
        let hadith = pool[(dayOfYear / collections.count) % pool.count]
        return DailyLibraryHadith(collection: collection, sectionNumber: 1, hadith: hadith)
    }
}
