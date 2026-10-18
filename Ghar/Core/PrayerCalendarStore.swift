import Foundation

struct MosqueFacilities: Codable {
    var womenSpace: Bool?
    var janazaPrayer: Bool?
    var aidPrayer: Bool?
    var childrenCourses: Bool?
    var adultCourses: Bool?
    var ramadanMeal: Bool?
    var handicapAccessibility: Bool?
    var ablutions: Bool?
    var parking: Bool?
    var phone: String?
    var email: String?
    var site: String?
    var association: String?

    var hasAnyService: Bool {
        [womenSpace, janazaPrayer, aidPrayer, childrenCourses, adultCourses,
         ramadanMeal, handicapAccessibility, ablutions, parking].contains { $0 == true }
    }

    var hasAnyContact: Bool {
        phone != nil || email != nil || site != nil || association != nil
    }
}

struct StoredPrayerCalendar: Codable {
    let slug: String
    let mosqueName: String
    let localisation: String?
    let timezone: String?
    let imsakNbMinBeforeFajr: Int
    let jumuaTime: String?
    let jumuaTime2: String?
    let fetchedAt: Date
    let calendar: [[String: [String]]]
    let iqamaCalendar: [[String: [String]]]?
    var facilities: MosqueFacilities? = nil
}

final class PrayerCalendarStore {
    static let shared = PrayerCalendarStore()

    private var cachedCalendar: StoredPrayerCalendar?
    private let staleAfterDays = 30

    private init() {}

    private var directoryURL: URL? {
        guard let container = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: AppConstants.appGroupSuiteName
        ) else { return nil }
        return container.appendingPathComponent("PrayerCalendars", isDirectory: true)
    }

    private func fileURL(for slug: String) -> URL? {
        let safeName = slug.replacingOccurrences(of: "/", with: "_")
        return directoryURL?.appendingPathComponent("\(safeName).json")
    }

    func save(_ stored: StoredPrayerCalendar) {
        guard let directory = directoryURL,
              let url = fileURL(for: stored.slug),
              let data = try? JSONEncoder().encode(stored) else { return }

        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: url, options: .atomic)

        if cachedCalendar?.slug == stored.slug {
            cachedCalendar = stored
        }
    }

    func load(slug: String) -> StoredPrayerCalendar? {
        if let cached = cachedCalendar, cached.slug == slug {
            return cached
        }

        guard let url = fileURL(for: slug),
              let data = try? Data(contentsOf: url),
              let stored = try? JSONDecoder().decode(StoredPrayerCalendar.self, from: data) else {
            return nil
        }

        cachedCalendar = stored
        return stored
    }

    func delete(slug: String) {
        guard let url = fileURL(for: slug) else { return }
        try? FileManager.default.removeItem(at: url)
        if cachedCalendar?.slug == slug {
            cachedCalendar = nil
        }
    }

    func isStale(slug: String) -> Bool {
        guard let stored = load(slug: slug) else { return true }
        let age = Date().timeIntervalSince(stored.fetchedAt)
        return age > Double(staleAfterDays) * 86_400
    }

    func times(on date: Date, slug: String) -> [String]? {
        guard let stored = load(slug: slug) else { return nil }
        return dayValues(in: stored.calendar, on: date)
    }

    func iqamaTimes(on date: Date, slug: String) -> [String]? {
        guard let stored = load(slug: slug),
              let iqamaCalendar = stored.iqamaCalendar else { return nil }
        return dayValues(in: iqamaCalendar, on: date)
    }

    static let dayPrayerNames = ["Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]

    func prayerDates(on date: Date, slug: String) -> [(name: String, time: Date)]? {
        guard let dayTimes = times(on: date, slug: slug), dayTimes.count >= 6 else { return nil }

        let calendar = Calendar.current
        let dayStart = calendar.startOfDay(for: date)

        var result: [(name: String, time: Date)] = []
        for (index, name) in Self.dayPrayerNames.enumerated() {
            let parts = dayTimes[index].split(separator: ":").compactMap { Int($0) }
            guard parts.count >= 2,
                  let time = calendar.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: dayStart) else {
                continue
            }
            result.append((name, time))
        }

        return result.isEmpty ? nil : result
    }

    private func dayValues(in yearData: [[String: [String]]], on date: Date) -> [String]? {
        let calendar = Calendar.current
        let monthIndex = calendar.component(.month, from: date) - 1
        let dayKey = String(calendar.component(.day, from: date))

        guard monthIndex >= 0, monthIndex < yearData.count else { return nil }
        return yearData[monthIndex][dayKey]
    }
}
