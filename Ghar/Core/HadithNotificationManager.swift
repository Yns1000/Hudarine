import Foundation
import UserNotifications
import WidgetKit

final class HadithNotificationManager {
    static let shared = HadithNotificationManager()

    static let enabledKey = "hadithNotifEnabled"
    static let hourKey = "hadithNotifHour"
    static let minuteKey = "hadithNotifMinute"

    private let historyKey = "hadithNotifHistory"
    private let assignmentsKey = "hadithDailyAssignments"
    private let identifierPrefix = "hadithDaily-"
    private let horizonDays = 7
    private let repeatCooldownDays = 90
    private let maxBodyLength = 220
    private let minBodyLength = 30

    private let defaults = UserDefaults.standard

    var pendingTap: (collectionId: String, section: Int, number: Double)?

    private init() {}

    var isEnabled: Bool {
        get { defaults.object(forKey: Self.enabledKey) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Self.enabledKey) }
    }

    var hour: Int {
        get { defaults.object(forKey: Self.hourKey) as? Int ?? 8 }
        set { defaults.set(newValue, forKey: Self.hourKey) }
    }

    var minute: Int {
        get { defaults.object(forKey: Self.minuteKey) as? Int ?? 0 }
        set { defaults.set(newValue, forKey: Self.minuteKey) }
    }

    private struct Assignment: Codable {
        let collectionId: String
        let section: Int
        let number: Double

        var hadithId: String { "\(collectionId):\(number)" }
    }

    private func dayKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd"
        return formatter.string(from: date)
    }

    private func hadithDayStart(offset: Int, from now: Date = Date()) -> Date {
        let calendar = Calendar.current
        let todayBoundary = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: now) ?? now
        let base = now >= todayBoundary
            ? todayBoundary
            : (calendar.date(byAdding: .day, value: -1, to: todayBoundary) ?? todayBoundary)
        return calendar.date(byAdding: .day, value: offset, to: base) ?? base
    }

    func currentDailyHadith() async -> DailyLibraryHadith? {
        let invalidated = await ensureAssignments()
        let key = dayKey(for: hadithDayStart(offset: 0))
        guard let assignment = loadAssignments()[key] else { return nil }
        let daily = await resolve(assignment)
        if daily != nil && (invalidated || !snapshotIsCurrent()) {
            await refreshWidgetSnapshot()
        }
        return daily
    }

    private func snapshotIsCurrent() -> Bool {
        guard let data = AppGroup.shared.data(forKey: "hadithWidgetSnapshot"),
              let raw = try? JSONDecoder().decode([[String: String]].self, from: data),
              !raw.isEmpty else { return false }
        let currentStart = hadithDayStart(offset: 0).timeIntervalSince1970
        return raw.contains { dict in
            guard let fire = dict["fireDate"], let timestamp = TimeInterval(fire) else { return false }
            return abs(timestamp - currentStart) < 60
        }
    }

    func reschedule() async {
        let center = UNUserNotificationCenter.current()

        let pending = await center.pendingNotificationRequests()
        let hadithIdentifiers = pending.map(\.identifier).filter { $0.hasPrefix(identifierPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: hadithIdentifiers)

        await ensureAssignments()
        await refreshWidgetSnapshot()

        guard isEnabled else { return }

        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }

        let assignments = loadAssignments()
        let calendar = Calendar.current
        let now = Date()

        for offset in 0..<horizonDays {
            let fireDate = hadithDayStart(offset: offset)
            guard fireDate > now else { continue }

            let key = dayKey(for: fireDate)
            guard let assignment = assignments[key],
                  let daily = await resolve(assignment) else { continue }

            let content = UNMutableNotificationContent()
            content.title = String(localized: "Hadith of the day", bundle: LanguageManager.bundle)
            content.subtitle = "\(daily.collection.localizedName) · \(daily.hadith.displayNumber)"
            content.body = daily.hadith.translationText
            content.sound = .default
            content.userInfo = [
                "hadithCollection": assignment.collectionId,
                "hadithSection": assignment.section,
                "hadithNumber": assignment.number
            ]

            var components = calendar.dateComponents([.year, .month, .day], from: fireDate)
            components.hour = hour
            components.minute = minute

            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            try? await center.add(UNNotificationRequest(
                identifier: "\(identifierPrefix)\(key)",
                content: content,
                trigger: trigger
            ))
        }
    }

    @discardableResult
    private func ensureAssignments() async -> Bool {
        var history = loadHistory()
        var assignments = loadAssignments()

        let cutoff = Calendar.current.date(byAdding: .day, value: -repeatCooldownDays, to: Date()) ?? Date()
        history = history.filter { $0.value > cutoff }

        let currentKey = dayKey(for: hadithDayStart(offset: 0))
        assignments = assignments.filter { $0.key >= currentKey }

        // Invalide les assignations existantes qui pointent vers une simple notice
        // de chaîne de transmission ("This hadith has been narrated likewise...")
        var invalidated = false
        for (key, assignment) in assignments {
            if let daily = await resolve(assignment), Self.isChainNotice(daily.hadith.translationText) {
                assignments[key] = nil
                invalidated = true
            }
        }

        for offset in 0..<horizonDays {
            let key = dayKey(for: hadithDayStart(offset: offset))
            guard assignments[key] == nil else { continue }

            var excluded = Set(history.keys)
            excluded.formUnion(assignments.values.map(\.hadithId))

            if excluded.count > 400 {
                history = [:]
                excluded = Set(assignments.values.map(\.hadithId))
            }

            guard let pick = await pickHadith(excluding: excluded) else { continue }
            assignments[key] = pick
            history[pick.hadithId] = hadithDayStart(offset: offset)
        }

        saveHistory(history)
        saveAssignments(assignments)
        return invalidated
    }

    func refreshWidgetSnapshot() async {
        let assignments = loadAssignments()
        var snapshot: [[String: String]] = []

        for offset in 0..<horizonDays {
            let fireDate = hadithDayStart(offset: offset)
            let key = dayKey(for: fireDate)
            guard let assignment = assignments[key],
                  let daily = await resolve(assignment) else { continue }

            snapshot.append([
                "fireDate": String(fireDate.timeIntervalSince1970),
                "collectionId": assignment.collectionId,
                "section": String(assignment.section),
                "number": String(assignment.number),
                "title": String(localized: "Hadith of the day", bundle: LanguageManager.bundle),
                "source": "\(daily.collection.localizedName) · \(daily.hadith.displayNumber)",
                "arabic": daily.hadith.arabicText,
                "translation": daily.hadith.translationText
            ])
        }

        guard !snapshot.isEmpty,
              let data = try? JSONEncoder().encode(snapshot) else { return }
        AppGroup.shared.set(data, forKey: "hadithWidgetSnapshot")
        WidgetCenter.shared.reloadTimelines(ofKind: "GharHadithWidget")
    }

    private func pickHadith(excluding excluded: Set<String>) async -> Assignment? {
        var attempts: [HadithCollection] = []
        for _ in 0..<6 {
            if let collection = HadithCollection.all.randomElement() {
                attempts.append(collection)
            }
        }
        if let nawawi = HadithCollection.all.first(where: { $0.id == "nawawi" }) {
            attempts.append(nawawi)
        }

        for collection in attempts {
            guard let sections = try? await HadithLibraryService.shared.sections(for: collection) else { continue }
            let validSections = sections.filter { $0.count > 0 }
            guard let section = collection.id == "nawawi" || collection.id == "qudsi"
                ? validSections.first
                : validSections.randomElement() else { continue }

            guard let hadiths = try? await HadithLibraryService.shared.hadiths(
                collection: collection,
                section: section.number
            ) else { continue }

            let candidates = hadiths.filter { hadith in
                let length = hadith.translationText.count
                guard length >= minBodyLength && length <= maxBodyLength else { return false }
                guard !isWeak(hadith.grades) else { return false }
                guard !Self.isChainNotice(hadith.translationText) else { return false }
                return !excluded.contains("\(collection.id):\(hadith.number)")
            }

            if let pick = candidates.randomElement() {
                return Assignment(collectionId: collection.id, section: section.number, number: pick.number)
            }
        }

        return nil
    }

    // Notices d'isnad sans matn : "narré de même par une autre chaîne", etc.
    // Elles font partie du recueil mais n'ont aucun sens isolées en hadith du jour.
    static func isChainNotice(_ text: String) -> Bool {
        let lower = text.lowercased()
        let patterns = [
            "chain of transmitters", "chain of narrators",
            "same chain", "another chain", "different chain",
            "narrated likewise", "narrated similarly", "a similar hadith",
            "hadith like this", "the previous hadith",
            "this hadith has been narrated", "this hadith has been transmitted",
            "has been narrated on the authority", "has been transmitted on the authority",
            "the rest of the hadith is the same", "with a slight variation",
            "chaîne de transmission", "chaîne de transmetteurs", "même chaîne",
            "un hadith similaire", "un hadith semblable", "une autre chaîne",
            "chaîne de rapporteurs", "mentionné ci-dessus", "mentionnée ci-dessus",
            "rapporté de même", "une version similaire", "une version semblable"
        ]
        return patterns.contains { lower.contains($0) }
    }

    private func isWeak(_ grades: [String]) -> Bool {
        grades.contains { grade in
            let lower = grade.lowercased()
            return lower.contains("da'if") || lower.contains("daif") || lower.contains("weak")
                || lower.contains("maudu") || lower.contains("munkar") || lower.contains("batil")
        }
    }

    private func resolve(_ assignment: Assignment) async -> DailyLibraryHadith? {
        guard let collection = HadithCollection.all.first(where: { $0.id == assignment.collectionId }),
              let hadiths = try? await HadithLibraryService.shared.hadiths(
                collection: collection,
                section: assignment.section
              ),
              let hadith = hadiths.first(where: { $0.number == assignment.number }) else { return nil }
        return DailyLibraryHadith(collection: collection, sectionNumber: assignment.section, hadith: hadith)
    }

    private func loadHistory() -> [String: Date] {
        guard let data = defaults.data(forKey: historyKey),
              let decoded = try? JSONDecoder().decode([String: Date].self, from: data) else { return [:] }
        return decoded
    }

    private func saveHistory(_ history: [String: Date]) {
        if let data = try? JSONEncoder().encode(history) {
            defaults.set(data, forKey: historyKey)
        }
    }

    private func loadAssignments() -> [String: Assignment] {
        guard let data = defaults.data(forKey: assignmentsKey),
              let decoded = try? JSONDecoder().decode([String: Assignment].self, from: data) else { return [:] }
        return decoded
    }

    private func saveAssignments(_ assignments: [String: Assignment]) {
        if let data = try? JSONEncoder().encode(assignments) {
            defaults.set(data, forKey: assignmentsKey)
        }
    }
}
