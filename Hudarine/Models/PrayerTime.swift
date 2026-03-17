import Foundation
import SwiftUI
import CoreLocation

enum PrayerName: String, CaseIterable, Identifiable {
    case imsak = "Imsak"
    case fajr = "Fajr"
    case sunrise = "Sunrise"
    case dhuhr = "Dhuhr"
    case jumua = "Jumu'ah"
    case asr = "Asr"
    case maghrib = "Maghrib"
    case isha = "Isha"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .imsak: return "fork.knife"
        case .fajr: return "moon.haze.fill"
        case .sunrise: return "sunrise.fill"
        case .dhuhr: return "sun.max.fill"
        case .jumua: return "star.fill"
        case .asr: return "sun.haze.fill"
        case .maghrib: return "sunset.fill"
        case .isha: return "moon.stars.fill"
        }
    }

    var gradientColors: [Color] {
        switch self {
        case .imsak: return [Theme.Colors.primaryDark, Theme.Colors.primary]
        case .fajr: return [Theme.Colors.primaryDark, Theme.Colors.primary]
        case .sunrise: return [Theme.Colors.secondary, Theme.Colors.secondaryLight]
        case .dhuhr: return [Theme.Colors.primary, Theme.Colors.primaryLight]
        case .jumua: return [Theme.Colors.secondary, Theme.Colors.accentWarm]
        case .asr: return [Theme.Colors.primaryLight, Theme.Colors.accent]
        case .maghrib: return [Theme.Colors.accentWarm, Theme.Colors.secondary]
        case .isha: return [Theme.Colors.primaryDark, Theme.Colors.gradientEnd]
        }
    }

    var isSalat: Bool {
        switch self {
        case .imsak, .sunrise: return false
        default: return true
        }
    }
}

struct PrayerEntry: Identifiable {
    let name: PrayerName
    var time: Date
    var isNext: Bool
    var isPassed: Bool
    var isCurrent: Bool = false
    var iqamaTime: Date?

    var id: String { name.rawValue }

    var formattedTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: time)
    }

    var formattedIqamaTime: String? {
        guard let iqama = iqamaTime else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: iqama)
    }
}

struct MawaqitConfData {
    let name: String?
    let localisation: String?
    let shuruq: String?
    let todayTimes: [String]?
    let isFromCalendar: Bool
    let imsakNbMinBeforeFajr: Int
    let tomorrowTimes: [String]?
    let jumuaTime: String?
    let jumuaTime2: String?
    let iqamaTimes: [String]?
    let aidPrayerTime: String?
    let aidPrayerTime2: String?

    init(from data: Data) throws {
        guard let dict = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw MawaqitError.parsingError
        }
        name = dict["name"] as? String
        localisation = dict["localisation"] as? String
        shuruq = dict["shuruq"] as? String

        if let intVal = dict["imsakNbMinBeforeFajr"] as? Int {
            imsakNbMinBeforeFajr = intVal
        } else if let strVal = dict["imsakNbMinBeforeFajr"] as? String, let parsed = Int(strVal) {
            imsakNbMinBeforeFajr = parsed
        } else {
            imsakNbMinBeforeFajr = 0
        }

        jumuaTime = dict["jumua"] as? String ?? dict["jumuaTime"] as? String
        jumuaTime2 = dict["jumua2"] as? String ?? dict["jumuaTime2"] as? String

        let cal = Calendar.current
        let now = Date()
        let monthIndex = cal.component(.month, from: now) - 1
        let dayKey = String(cal.component(.day, from: now))

        let calendarData = dict["calendar"] as? [[String: [String]]]

        if let calendar = calendarData,
           monthIndex < calendar.count,
           let dayTimes = calendar[monthIndex][dayKey],
           dayTimes.count >= 6 {
            todayTimes = dayTimes
            isFromCalendar = true
        } else {
            if let raw = dict["times"] as? [String] {
                todayTimes = raw
            } else if let nested = dict["times"] as? [[String]], let first = nested.first {
                todayTimes = first
            } else {
                todayTimes = nil
            }
            isFromCalendar = false
        }

        if let calendar = calendarData,
           let tomorrow = cal.date(byAdding: .day, value: 1, to: now) {
            let tomorrowMonthIndex = cal.component(.month, from: tomorrow) - 1
            let tomorrowDayKey = String(cal.component(.day, from: tomorrow))
            if tomorrowMonthIndex < calendar.count,
               let tmrwTimes = calendar[tomorrowMonthIndex][tomorrowDayKey],
               !tmrwTimes.isEmpty {
                tomorrowTimes = tmrwTimes
            } else {
                tomorrowTimes = nil
            }
        } else {
            tomorrowTimes = nil
        }

        if let aid = dict["aidPrayerTime"] as? String, !aid.isEmpty {
            aidPrayerTime = aid
        } else {
            aidPrayerTime = nil
        }

        if let aid2 = dict["aidPrayerTime2"] as? String, !aid2.isEmpty {
            aidPrayerTime2 = aid2
        } else {
            aidPrayerTime2 = nil
        }

        let iqamaCalendarData = dict["iqamaCalendar"] as? [[String: [String]]]
        if let iqaCal = iqamaCalendarData,
           monthIndex < iqaCal.count,
           let dayIqama = iqaCal[monthIndex][dayKey],
           dayIqama.count >= 5 {
            iqamaTimes = dayIqama
        } else {
            iqamaTimes = nil
        }
    }
}

struct MosqueSearchResult: Decodable, Identifiable, Equatable, Hashable {
    let uuid: String
    let name: String
    let slug: String?
    let proximity: Double?
    let localisation: String?
    let latitude: Double?
    let longitude: Double?

    var id: String { uuid }

    var coordinate: CLLocationCoordinate2D? {
        guard let lat = latitude, let lon = longitude else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    var formattedDistance: String? {
        guard let distInMeters = proximity else { return nil }
        let distInKm = distInMeters / 1000.0
        if distInKm < 1 {
            return "\(Int(distInMeters))m"
        }
        return String(format: "%.1fkm", distInKm)
    }

    var translatedName: String {
        if MosqueTranslationService.nameIsArabic(name) {
            return MosqueTranslationService.translateArabicName(name)
        }
        return name
    }
}
