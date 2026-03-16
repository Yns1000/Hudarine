import Foundation

struct IslamicEvent: Codable {
    let month: Int
    let day: Int
    let name: String
}

struct SpecialDaysResponse: Codable {
    let code: Int
    let status: String
    let data: [IslamicEvent]
}

final class IslamicCalendarService {
    static let shared = IslamicCalendarService()
    private init() {}

    private static let cacheKey = "cachedIslamicEvents"
    private static let cacheTimestampKey = "cachedIslamicEventsTimestamp"
    private static let cacheDuration: TimeInterval = 365 * 24 * 60 * 60

    private var cachedEvents: [IslamicEvent]?

    private static let majorEventNames: Set<String> = [
        "Ashura",
        "Mawlid (Birth) al-Nabi",
        "Lailat-ul-Miraj",
        "Lailat-ul-Bara'at",
        "1st Day of Ramadan",
        "Lailat-ul-Qadr",
        "Eid-ul-Fitr",
        "Eid-ul-Adha",
        "Arafa",
        "Hajj",
        "Treaty of Hudaybiyya"
    ]

    private static let nameMapping: [String: String] = [
        "Ashura": "Ashura",
        "Mawlid (Birth) al-Nabi ﷺ": "Mawlid an-Nabi",
        "Lailat-ul-Miraj": "Isra & Mi'raj",
        "Lailat-ul-Bara'at": "Night of Bara'at",
        "1st Day of Ramadan": "Start of Ramadan",
        "Lailat-ul-Qadr": "Laylat al-Qadr ?",
        "Eid-ul-Fitr": "Eid al-Fitr",
        "Eid-ul-Adha": "Eid al-Adha",
        "Arafa": "Day of Arafat",
        "Hajj": "Hajj",
        "Treaty of Hudaybiyya": "Treaty of Hudaybiyya"
    ]

    func fetchSpecialDays() async -> [IslamicEvent] {
        if let cached = loadFromCache() {
            return cached
        }

        do {
            let url = URL(string: "https://api.aladhan.com/v1/specialDays")!
            let (data, response) = try await URLSession.shared.data(from: url)

            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                return fallbackEvents()
            }

            let decoded = try JSONDecoder().decode(SpecialDaysResponse.self, from: data)
            let filtered = filterMajorEvents(decoded.data)
            saveToCache(filtered)
            cachedEvents = filtered
            return filtered
        } catch {
            return fallbackEvents()
        }
    }

    func getEventName(month: Int, day: Int) -> String? {
        if let events = cachedEvents ?? loadFromCache() {
            cachedEvents = events
            let match = events.first { $0.month == month && $0.day == day }
            return match?.name
        }
        return Self.fallbackEventName(month: month, day: day)
    }

    private func filterMajorEvents(_ events: [IslamicEvent]) -> [IslamicEvent] {
        var seen = Set<String>()
        var result: [IslamicEvent] = []

        for event in events {
            let baseName = event.name.replacingOccurrences(of: " ﷺ", with: "")
            guard Self.majorEventNames.contains(where: { baseName.contains($0) }) else { continue }

            let key = "\(event.month)-\(event.day)"
            guard !seen.contains(key) else { continue }
            seen.insert(key)

            let mappedName = Self.nameMapping.first { baseName.contains($0.key) }?.value ?? event.name
            result.append(IslamicEvent(month: event.month, day: event.day, name: mappedName))
        }

        result.append(contentsOf: Self.extraEvents.filter { extra in
            !result.contains { $0.month == extra.month && $0.day == extra.day }
        })

        return result
    }

    private static let extraEvents: [IslamicEvent] = [
        IslamicEvent(month: 1, day: 1, name: "Islamic New Year"),
        IslamicEvent(month: 1, day: 9, name: "Tasu'a"),
        IslamicEvent(month: 8, day: 15, name: "Night of Bara'at"),
        IslamicEvent(month: 10, day: 2, name: "Eid al-Fitr"),
        IslamicEvent(month: 10, day: 3, name: "Eid al-Fitr"),
        IslamicEvent(month: 12, day: 8, name: "Day of Tarwiyah"),
        IslamicEvent(month: 12, day: 11, name: "Ayyam at-Tashreeq"),
        IslamicEvent(month: 12, day: 12, name: "Ayyam at-Tashreeq"),
        IslamicEvent(month: 12, day: 13, name: "Ayyam at-Tashreeq"),
    ]

    private func saveToCache(_ events: [IslamicEvent]) {
        if let data = try? JSONEncoder().encode(events) {
            UserDefaults.standard.set(data, forKey: Self.cacheKey)
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: Self.cacheTimestampKey)
        }
    }

    private func loadFromCache() -> [IslamicEvent]? {
        let timestamp = UserDefaults.standard.double(forKey: Self.cacheTimestampKey)
        guard timestamp > 0 else { return nil }

        let age = Date().timeIntervalSince1970 - timestamp
        guard age < Self.cacheDuration else { return nil }

        guard let data = UserDefaults.standard.data(forKey: Self.cacheKey),
              let events = try? JSONDecoder().decode([IslamicEvent].self, from: data) else {
            return nil
        }
        return events
    }

    func fallbackEvents() -> [IslamicEvent] {
        var result: [IslamicEvent] = []
        let fallbacks: [(Int, Int, String)] = [
            (1, 1, "Islamic New Year"),
            (1, 9, "Tasu'a"),
            (1, 10, "Ashura"),
            (3, 12, "Mawlid an-Nabi"),
            (7, 27, "Isra & Mi'raj"),
            (8, 15, "Night of Bara'at"),
            (9, 1, "Start of Ramadan"),
            (9, 21, "Laylat al-Qadr ?"),
            (9, 23, "Laylat al-Qadr ?"),
            (9, 25, "Laylat al-Qadr ?"),
            (9, 27, "Laylat al-Qadr ?"),
            (9, 29, "Laylat al-Qadr ?"),
            (10, 1, "Eid al-Fitr"),
            (10, 2, "Eid al-Fitr"),
            (10, 3, "Eid al-Fitr"),
            (12, 8, "Day of Tarwiyah"),
            (12, 9, "Day of Arafat"),
            (12, 10, "Eid al-Adha"),
            (12, 11, "Ayyam at-Tashreeq"),
            (12, 12, "Ayyam at-Tashreeq"),
            (12, 13, "Ayyam at-Tashreeq"),
        ]
        for (m, d, n) in fallbacks {
            result.append(IslamicEvent(month: m, day: d, name: n))
        }
        return result
    }

    static func fallbackEventName(month: Int, day: Int) -> String? {
        switch (month, day) {
        case (1, 1): return "Islamic New Year"
        case (1, 9): return "Tasu'a"
        case (1, 10): return "Ashura"
        case (3, 12): return "Mawlid an-Nabi"
        case (7, 27): return "Isra & Mi'raj"
        case (8, 15): return "Night of Bara'at"
        case (9, 1): return "Start of Ramadan"
        case (9, 21), (9, 23), (9, 25), (9, 27), (9, 29): return "Laylat al-Qadr ?"
        case (10, 1), (10, 2), (10, 3): return "Eid al-Fitr"
        case (12, 8): return "Day of Tarwiyah"
        case (12, 9): return "Day of Arafat"
        case (12, 10): return "Eid al-Adha"
        case (12, 11), (12, 12), (12, 13): return "Ayyam at-Tashreeq"
        default: return nil
        }
    }
}
