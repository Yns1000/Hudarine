import SwiftUI

enum CalendarMode: String, CaseIterable {
    case hijri = "Hijri"
    case gregorian = "Gregorian"
}

@Observable
final class HijriCalendarViewModel {
    private let hijri = Calendar(identifier: .islamicCivil)
    private let gregorian = Calendar.current
    private var apiEvents: [IslamicEvent]?

    var calendarMode: CalendarMode = .hijri
    var currentMonthDate: Date = Date()
    var days: [HijriDay] = []

    var currentHijriMonth: Int {
        hijri.component(.month, from: currentMonthDate)
    }

    var currentHijriYear: Int {
        hijri.component(.year, from: currentMonthDate)
    }

    var currentGregorianMonth: Int {
        gregorian.component(.month, from: currentMonthDate)
    }

    var currentGregorianYear: Int {
        gregorian.component(.year, from: currentMonthDate)
    }

    var monthName: String {
        Self.hijriMonthNames[currentHijriMonth - 1]
    }

    var monthYearTitle: String {
        if calendarMode == .hijri {
            return "\(monthName) \(currentHijriYear)"
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: currentMonthDate).capitalized
    }

    var subtitle: String {
        if calendarMode == .hijri {
            return gregorianRange
        }
        return "\(monthName) \(currentHijriYear)"
    }

    var gregorianRange: String {
        guard let first = days.first, let last = days.last else { return "" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "d MMM"
        let startMonth = gregorian.component(.month, from: first.date)
        let endMonth = gregorian.component(.month, from: last.date)
        if startMonth == endMonth {
            let dayStart = gregorian.component(.day, from: first.date)
            let dayEnd = gregorian.component(.day, from: last.date)
            formatter.dateFormat = "MMM yyyy"
            return "\(dayStart)-\(dayEnd) \(formatter.string(from: first.date))"
        }
        return "\(formatter.string(from: first.date)) - \(formatter.string(from: last.date))"
    }

    init() {
        generateDays()
    }

    func loadEvents() async {
        let events = await IslamicCalendarService.shared.fetchSpecialDays()
        await MainActor.run {
            apiEvents = events
            generateDays()
        }
    }

    func nextMonth() {
        if calendarMode == .hijri {
            guard let next = hijri.date(byAdding: .month, value: 1, to: currentMonthDate) else { return }
            currentMonthDate = next
        } else {
            guard let next = gregorian.date(byAdding: .month, value: 1, to: currentMonthDate) else { return }
            currentMonthDate = next
        }
        generateDays()
    }

    func previousMonth() {
        if calendarMode == .hijri {
            guard let prev = hijri.date(byAdding: .month, value: -1, to: currentMonthDate) else { return }
            currentMonthDate = prev
        } else {
            guard let prev = gregorian.date(byAdding: .month, value: -1, to: currentMonthDate) else { return }
            currentMonthDate = prev
        }
        generateDays()
    }

    func goToToday() {
        currentMonthDate = Date()
        generateDays()
    }

    func switchMode(_ mode: CalendarMode) {
        calendarMode = mode
        currentMonthDate = Date()
        generateDays()
    }

    var firstWeekdayOffset: Int {
        guard let firstDay = days.first else { return 0 }
        let weekday = gregorian.component(.weekday, from: firstDay.date)
        let mondayBased = (weekday + 5) % 7
        return mondayBased
    }

    func generateDays() {
        if calendarMode == .hijri {
            generateHijriDays()
        } else {
            generateGregorianDays()
        }
    }

    private func eventName(month: Int, day: Int) -> String? {
        if let events = apiEvents {
            return events.first { $0.month == month && $0.day == day }?.name
        }
        return IslamicCalendarService.shared.getEventName(month: month, day: day)
    }

    private func generateHijriDays() {
        let month = hijri.component(.month, from: currentMonthDate)
        let year = hijri.component(.year, from: currentMonthDate)

        guard let range = hijri.range(of: .day, in: .month, for: currentMonthDate) else {
            days = []
            return
        }

        let today = gregorian.startOfDay(for: Date())
        var result: [HijriDay] = []

        for day in range {
            var components = DateComponents()
            components.year = year
            components.month = month
            components.day = day

            guard let date = hijri.date(from: components) else { continue }

            let gregorianWeekday = gregorian.component(.weekday, from: date)
            let isMonday = gregorianWeekday == 2
            let isThursday = gregorianWeekday == 5

            let isWhite = [13, 14, 15].contains(day)
            let isSunnah = isMonday || isThursday
            let event = eventName(month: month, day: day)
            let isToday = gregorian.startOfDay(for: date) == today

            result.append(HijriDay(
                date: date,
                hijriDay: day,
                hijriMonth: month,
                hijriYear: year,
                isWhiteDay: isWhite,
                isSunnahFastingDay: isSunnah,
                eventName: event,
                isToday: isToday
            ))
        }

        days = result
    }

    private func generateGregorianDays() {
        let month = gregorian.component(.month, from: currentMonthDate)
        let year = gregorian.component(.year, from: currentMonthDate)

        guard let range = gregorian.range(of: .day, in: .month, for: currentMonthDate) else {
            days = []
            return
        }

        let today = gregorian.startOfDay(for: Date())
        var result: [HijriDay] = []

        for day in range {
            var components = DateComponents()
            components.year = year
            components.month = month
            components.day = day

            guard let date = gregorian.date(from: components) else { continue }

            let hijriMonth = hijri.component(.month, from: date)
            let hijriDay = hijri.component(.day, from: date)
            let hijriYear = hijri.component(.year, from: date)

            let gregorianWeekday = gregorian.component(.weekday, from: date)
            let isMonday = gregorianWeekday == 2
            let isThursday = gregorianWeekday == 5

            let isWhite = [13, 14, 15].contains(hijriDay)
            let isSunnah = isMonday || isThursday
            let event = eventName(month: hijriMonth, day: hijriDay)
            let isToday = gregorian.startOfDay(for: date) == today

            result.append(HijriDay(
                date: date,
                hijriDay: hijriDay,
                hijriMonth: hijriMonth,
                hijriYear: hijriYear,
                isWhiteDay: isWhite,
                isSunnahFastingDay: isSunnah,
                eventName: event,
                isToday: isToday,
                gregorianDay: day
            ))
        }

        days = result
    }

    static func isMoonDependent(month: Int, day: Int) -> Bool {
        switch (month, day) {
        case (9, 1):
            return true
        case (9, 21), (9, 23), (9, 25), (9, 27), (9, 29):
            return true
        case (10, 1), (10, 2), (10, 3):
            return true
        case (12, 9), (12, 10), (12, 11), (12, 12), (12, 13):
            return true
        case (8, 15):
            return true
        default:
            return false
        }
    }

    static let hijriMonthNames = [
        "Muharram", "Safar", "Rabi' al-Awwal", "Rabi' ath-Thani",
        "Jumada al-Ula", "Jumada ath-Thaniyya", "Rajab", "Sha'ban",
        "Ramadan", "Shawwal", "Dhu al-Qi'dah", "Dhu al-Hijjah"
    ]

    static let weekdayHeaders = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
}
