import Foundation
import SwiftData

enum SunnahFrequency: String, Codable, CaseIterable, Identifiable {
    case daily
    case weekly
    case multipleTimes

    var id: String { rawValue }

    var label: String {
        switch self {
        case .daily: return String(localized: "Daily", bundle: LanguageManager.bundle)
        case .weekly: return String(localized: "Weekly", bundle: LanguageManager.bundle)
        case .multipleTimes: return String(localized: "Multiple / Day", bundle: LanguageManager.bundle)
        }
    }

    var icon: String {
        switch self {
        case .daily: return "arrow.trianglehead.2.clockwise"
        case .weekly: return "calendar"
        case .multipleTimes: return "clock.badge.checkmark"
        }
    }
}

struct ScheduledTimeSlot: Codable, Identifiable, Hashable {
    var id: UUID
    var hour: Int
    var minute: Int

    init(id: UUID = UUID(), hour: Int, minute: Int) {
        self.id = id
        self.hour = hour
        self.minute = minute
    }

    var displayTime: String {
        String(format: "%02d:%02d", hour, minute)
    }
}

@Model
final class SunnahHabit {
    var titleFr: String = ""
    var titleEn: String = ""
    var titleAr: String = ""
    var iconName: String = "star.fill"

    // Titre selon la langue de l'app, avec repli gracieux si une traduction manque
    // (habitudes personnalisées : seul titleEn est saisi, on l'affiche partout).
    var displayTitle: String {
        switch LanguageManager.current.resolvedCode {
        case "fr": return titleFr.isEmpty ? titleEn : titleFr
        case "ar": return titleAr.isEmpty ? (titleFr.isEmpty ? titleEn : titleFr) : titleAr
        default: return titleEn
        }
    }
    var category: String = "General"
    var frequencyRaw: String = "daily"
    var targetPerDay: Int = 1
    var completedDates: [Date] = []
    var sortOrder: Int = 0
    var isCustom: Bool = false
    var reminderEnabled: Bool = false
    var reminderHour: Int = 8
    var reminderMinute: Int = 0
    var weekDay: Int = 2
    var scheduledTimesRaw: String = "[]"

    var frequency: SunnahFrequency {
        get { SunnahFrequency(rawValue: frequencyRaw) ?? .daily }
        set { frequencyRaw = newValue.rawValue }
    }

    var scheduledTimes: [ScheduledTimeSlot] {
        get {
            guard let data = scheduledTimesRaw.data(using: .utf8),
                  let slots = try? JSONDecoder().decode([ScheduledTimeSlot].self, from: data)
            else { return [] }
            return slots.sorted { ($0.hour * 60 + $0.minute) < ($1.hour * 60 + $1.minute) }
        }
        set {
            if let data = try? JSONEncoder().encode(newValue),
               let json = String(data: data, encoding: .utf8) {
                scheduledTimesRaw = json
            }
        }
    }

    var weekDayName: String {
        let symbols = Calendar.current.shortWeekdaySymbols
        guard weekDay >= 1, weekDay <= 7 else { return "" }
        return symbols[weekDay - 1]
    }

    init(
        titleFr: String = "",
        titleEn: String,
        titleAr: String = "",
        iconName: String,
        category: String = "General",
        frequency: SunnahFrequency = .daily,
        targetPerDay: Int = 1,
        completedDates: [Date] = [],
        sortOrder: Int = 0,
        isCustom: Bool = false,
        reminderEnabled: Bool = false,
        reminderHour: Int = 8,
        reminderMinute: Int = 0,
        weekDay: Int = 2,
        scheduledTimes: [ScheduledTimeSlot] = []
    ) {
        self.titleFr = titleFr.isEmpty ? titleEn : titleFr
        self.titleEn = titleEn
        self.titleAr = titleAr
        self.iconName = iconName
        self.category = category
        self.frequencyRaw = frequency.rawValue
        self.targetPerDay = targetPerDay
        self.completedDates = completedDates
        self.sortOrder = sortOrder
        self.isCustom = isCustom
        self.reminderEnabled = reminderEnabled
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.weekDay = weekDay
        if let data = try? JSONEncoder().encode(scheduledTimes),
           let json = String(data: data, encoding: .utf8) {
            self.scheduledTimesRaw = json
        } else {
            self.scheduledTimesRaw = "[]"
        }
    }

    func isCompleted(on date: Date) -> Bool {
        completionsCount(on: date) >= targetPerDay
    }

    func completionsCount(on date: Date) -> Int {
        let calendar = Calendar.current
        return completedDates.filter { calendar.isDate($0, inSameDayAs: date) }.count
    }

    func addCompletion(for date: Date) {
        completedDates.append(date)
    }

    func removeCompletions(for date: Date) {
        let calendar = Calendar.current
        completedDates.removeAll { calendar.isDate($0, inSameDayAs: date) }
    }

    func toggleCompletion(for date: Date) {
        if completionsCount(on: date) >= targetPerDay {
            removeCompletions(for: date)
        } else {
            addCompletion(for: date)
        }
    }

    var notificationIdentifier: String {
        persistentModelID.hashValue.description
    }
}

struct SunnahHabitSeed: Decodable, Identifiable {
    let titleFr: String
    let titleEn: String
    let titleAr: String?
    let iconName: String
    let category: String
    let frequency: String
    let targetPerDay: Int
    let weekDay: Int?

    var id: String { titleEn }

    var displayTitle: String {
        switch LanguageManager.current.resolvedCode {
        case "fr": return titleFr
        case "ar": return (titleAr?.isEmpty == false) ? titleAr! : titleFr
        default: return titleEn
        }
    }

    var parsedFrequency: SunnahFrequency {
        SunnahFrequency(rawValue: frequency) ?? .daily
    }
}
