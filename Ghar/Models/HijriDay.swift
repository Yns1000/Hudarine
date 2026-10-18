import Foundation

struct HijriDay: Identifiable, Hashable {
    let id = UUID()
    let date: Date
    let hijriDay: Int
    let hijriMonth: Int
    let hijriYear: Int
    let isWhiteDay: Bool
    let isSunnahFastingDay: Bool
    let eventName: String?
    let isToday: Bool
    var gregorianDay: Int?

    var isMoonDependent: Bool {
        HijriCalendarViewModel.isMoonDependent(month: hijriMonth, day: hijriDay)
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(date)
        hasher.combine(hijriDay)
        hasher.combine(hijriMonth)
    }

    static func == (lhs: HijriDay, rhs: HijriDay) -> Bool {
        lhs.date == rhs.date && lhs.hijriDay == rhs.hijriDay && lhs.hijriMonth == rhs.hijriMonth
    }
}
