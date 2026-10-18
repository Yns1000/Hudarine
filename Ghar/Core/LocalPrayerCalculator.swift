import Foundation
import CoreLocation

struct LocalPrayerCalculator {
    let method: CalculationMethod
    let coordinate: CLLocationCoordinate2D
    let date: Date

    private let calendar = Calendar.current

    func calculate() -> [PrayerEntry] {
        _ = julianDate()
        let dayOfYear = Double(calendar.ordinality(of: .day, in: .year, for: date) ?? 1)
        let decl = sunDeclination(dayOfYear: dayOfYear)
        let eqt = equationOfTime(dayOfYear: dayOfYear)
        let lat = coordinate.latitude

        let transit = 12.0 + (-coordinate.longitude / 15.0) - (eqt / 60.0)
        let dhuhrTime = transit
        let sunriseAngle = sunAngleHourAngle(angle: 0.833, lat: lat, decl: decl)
        let fajrHA = sunAngleHourAngle(angle: method.fajrAngle, lat: lat, decl: decl)

        let fajr = dhuhrTime - fajrHA
        let sunrise = dhuhrTime - sunriseAngle
        let dhuhr = dhuhrTime + (1.0 / 60.0)
        let asr = dhuhrTime + asrHourAngle(lat: lat, decl: decl)
        let sunset = dhuhrTime + sunriseAngle
        let maghrib = sunset

        var isha: Double
        if let fixed = method.ishaFixedMinutes {
            isha = maghrib + Double(fixed) / 60.0
        } else {
            let ishaHA = sunAngleHourAngle(angle: method.ishaAngle, lat: lat, decl: decl)
            isha = dhuhrTime + ishaHA
        }

        let now = Date()
        let today = calendar.startOfDay(for: date)
        let tz = Double(TimeZone.current.secondsFromGMT(for: date)) / 3600.0

        func makeDate(_ hours: Double) -> Date {
            let adjusted = hours + tz
            let h = Int(adjusted)
            let m = Int((adjusted - Double(h)) * 60.0)
            return calendar.date(bySettingHour: h, minute: m, second: 0, of: today) ?? today
        }

        let fajrDate = makeDate(fajr)
        let sunriseDate = makeDate(sunrise)
        let dhuhrDate = makeDate(dhuhr)
        let asrDate = makeDate(asr)
        let maghribDate = makeDate(maghrib)
        let ishaDate = makeDate(isha)

        return [
            PrayerEntry(name: .fajr, time: fajrDate, isNext: false, isPassed: fajrDate <= now),
            PrayerEntry(name: .sunrise, time: sunriseDate, isNext: false, isPassed: sunriseDate <= now),
            PrayerEntry(name: .dhuhr, time: dhuhrDate, isNext: false, isPassed: dhuhrDate <= now),
            PrayerEntry(name: .asr, time: asrDate, isNext: false, isPassed: asrDate <= now),
            PrayerEntry(name: .maghrib, time: maghribDate, isNext: false, isPassed: maghribDate <= now),
            PrayerEntry(name: .isha, time: ishaDate, isNext: false, isPassed: ishaDate <= now),
        ]
    }

    private func julianDate() -> Double {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        var y = Double(comps.year ?? 2024)
        var m = Double(comps.month ?? 1)
        let d = Double(comps.day ?? 1)
        if m <= 2 { y -= 1; m += 12 }
        let a = floor(y / 100)
        let b = 2 - a + floor(a / 4)
        return floor(365.25 * (y + 4716)) + floor(30.6001 * (m + 1)) + d + b - 1524.5
    }

    private func sunDeclination(dayOfYear: Double) -> Double {
        let angle = (2.0 * .pi / 365.0) * (dayOfYear - 81.0)
        return 23.45 * sin(angle) * .pi / 180.0
    }

    private func equationOfTime(dayOfYear: Double) -> Double {
        let b = (2.0 * .pi / 365.0) * (dayOfYear - 81.0)
        return 9.87 * sin(2 * b) - 7.53 * cos(b) - 1.5 * sin(b)
    }

    private func sunAngleHourAngle(angle: Double, lat: Double, decl: Double) -> Double {
        let latRad = lat * .pi / 180.0
        let cosHA = (-sin(angle * .pi / 180.0) - sin(latRad) * sin(decl)) / (cos(latRad) * cos(decl))
        guard cosHA >= -1 && cosHA <= 1 else { return 0 }
        return acos(cosHA) * 180.0 / (.pi * 15.0)
    }

    private func asrHourAngle(lat: Double, decl: Double) -> Double {
        let latRad = lat * .pi / 180.0
        let shadowRatio = 1.0 + tan(abs(latRad - decl))
        let angle = atan(1.0 / shadowRatio) * 180.0 / .pi
        return sunAngleHourAngle(angle: 90 - angle, lat: lat, decl: decl)
    }
}
