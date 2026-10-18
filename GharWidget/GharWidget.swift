import WidgetKit
import SwiftUI
#if canImport(ActivityKit)
import ActivityKit
#endif

enum WidgetState {
    case placeholder
    case noMosque
    case prayer
}

struct PrayerWidgetEntry: TimelineEntry {
    let date: Date
    let mosqueName: String
    let prayerName: String
    let prayerTime: Date
    let prayerIcon: String
    let state: WidgetState
    let hijriDate: String
    let dailyPrayers: [(name: String, time: Date, icon: String, iqama: Date?)]
    let nextIqama: Date?
}

struct PrayerTimelineProvider: TimelineProvider {

    private let suiteName = AppConstants.appGroupSuiteName

    func placeholder(in context: Context) -> PrayerWidgetEntry {
        PrayerWidgetEntry(
            date: Date(),
            mosqueName: "Mosquée As-Salam",
            prayerName: "Fajr",
            prayerTime: Date().addingTimeInterval(3600),
            prayerIcon: "moon.haze.fill",
            state: .placeholder,
            hijriDate: "12 Ramadan 1445",
            dailyPrayers: [
                ("Fajr", Date().addingTimeInterval(-7200), "moon.haze.fill", nil),
                ("Dhuhr", Date().addingTimeInterval(-3600), "sun.max.fill", nil),
                ("Asr", Date().addingTimeInterval(3600), "sun.haze.fill", nil),
                ("Maghrib", Date().addingTimeInterval(7200), "sunset.fill", nil),
                ("Isha", Date().addingTimeInterval(10800), "moon.stars.fill", nil)
            ],
            nextIqama: nil
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (PrayerWidgetEntry) -> Void) {
        completion(buildSingleEntry() ?? placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerWidgetEntry>) -> Void) {
        let calendar = Calendar.current
        let now = Date()
        let startOfToday = calendar.startOfDay(for: now)
        let startOfTomorrow = calendar.date(byAdding: .day, value: 1, to: startOfToday) ?? now.addingTimeInterval(86_400)
        let fallbackRefresh = Date().addingTimeInterval(1800)

        guard let mosque = resolveMosque() else {
            completion(Timeline(entries: [emptyEntry()], policy: .after(fallbackRefresh)))
            return
        }

        guard let todayPrayers = dayPrayers(on: now, slug: mosque.slug) ?? legacyDayPrayers(slug: mosque.slug) else {
            completion(Timeline(entries: [emptyEntry()], policy: .after(fallbackRefresh)))
            return
        }

        let tomorrowPrayers = dayPrayers(on: startOfTomorrow, slug: mosque.slug)
        let tomorrowFajr = tomorrowPrayers?.first(where: { $0.name == "Fajr" })?.time
            ?? todayPrayers.first(where: { $0.name == "Fajr" }).flatMap {
                calendar.date(byAdding: .day, value: 1, to: $0.time)
            }

        var moments: [Date] = [now]
        for prayer in todayPrayers where prayer.time > now {
            moments.append(prayer.time.addingTimeInterval(1))
            moments.append(prayer.time.addingTimeInterval(600))
        }

        var entries: [PrayerWidgetEntry] = moments.compactMap { moment in
            makeEntry(
                at: moment,
                mosqueName: mosque.displayName,
                dayPrayers: todayPrayers,
                tomorrowFajr: tomorrowFajr,
                hijriDate: hijriString(for: moment)
            )
        }

        if let tomorrowPrayers {
            let dayAfterFajr = dayPrayers(
                on: calendar.date(byAdding: .day, value: 1, to: startOfTomorrow) ?? startOfTomorrow,
                slug: mosque.slug
            )?.first(where: { $0.name == "Fajr" })?.time

            if let midnightEntry = makeEntry(
                at: startOfTomorrow,
                mosqueName: mosque.displayName,
                dayPrayers: tomorrowPrayers,
                tomorrowFajr: dayAfterFajr,
                hijriDate: hijriString(for: startOfTomorrow)
            ) {
                entries.append(midnightEntry)
            }
        }

        if entries.isEmpty {
            entries = [emptyEntry()]
        }

        var policyDate = startOfTomorrow.addingTimeInterval(300)
        if let nextPrayerTime = todayPrayers.map(\.time).filter({ $0 > now }).min() {
            policyDate = min(policyDate, nextPrayerTime.addingTimeInterval(12 * 60))
        }

        let timeline = Timeline(entries: entries, policy: .after(policyDate))
        Task {
            await Self.endExpiredLiveActivities()
            completion(timeline)
        }
    }

    static func endExpiredLiveActivities() async {
        #if canImport(ActivityKit)
        if #available(iOS 16.2, *) {
            for activity in Activity<PrayerAttributes>.activities {
                let state = activity.content.state
                let expiryDate = (state.iqamaDate ?? state.targetDate.addingTimeInterval(10 * 60)).addingTimeInterval(10 * 60)
                if Date() > expiryDate {
                    await activity.end(nil, dismissalPolicy: .immediate)
                }
            }
        }
        #endif
    }

    private struct ResolvedMosque {
        let slug: String
        let displayName: String
    }

    private func resolveMosque() -> ResolvedMosque? {
        guard let defaults = UserDefaults(suiteName: suiteName),
              let mosquesData = defaults.data(forKey: AppConstants.Keys.savedMosquesData),
              let mosques = try? JSONDecoder().decode([WidgetSavedMosque].self, from: mosquesData),
              !mosques.isEmpty else { return nil }

        let currentIndex = defaults.integer(forKey: AppConstants.Keys.currentMosqueIndex)
        let safeIndex = max(0, min(currentIndex, mosques.count - 1))
        let mosque = mosques[safeIndex]

        let rawName = defaults.string(forKey: AppConstants.Keys.currentMosqueName) ?? mosque.name
        let displayName = MosqueTranslationService.nameIsArabic(rawName)
            ? MosqueTranslationService.translateArabicName(rawName)
            : rawName

        return ResolvedMosque(slug: mosque.slug, displayName: displayName)
    }

    private func dayPrayers(on date: Date, slug: String) -> [(name: String, time: Date, icon: String, iqama: Date?)]? {
        let store = PrayerCalendarStore.shared
        guard let raw = store.prayerDates(on: date, slug: slug) else { return nil }

        let calendar = Calendar.current
        let dayStart = calendar.startOfDay(for: date)
        let iqamaTimes = store.iqamaTimes(on: date, slug: slug)
        let iqamaMapping = ["Fajr": 0, "Dhuhr": 1, "Asr": 2, "Maghrib": 3, "Isha": 4]

        var result: [(name: String, time: Date, icon: String, iqama: Date?)] = []
        for entry in raw where isSalat(entry.name) {
            var iqamaDate: Date?
            if let iqamas = iqamaTimes,
               let index = iqamaMapping[entry.name],
               index < iqamas.count {
                iqamaDate = resolveIqamaDate(raw: iqamas[index], prayerTime: entry.time, dayStart: dayStart)
            }
            result.append((entry.name, entry.time, iconForPrayer(entry.name), iqamaDate))
        }

        let normalized = normalizedForDisplay(result, on: date)
        return normalized.isEmpty ? nil : normalized
    }

    private func normalizedForDisplay(
        _ prayers: [(name: String, time: Date, icon: String, iqama: Date?)],
        on date: Date
    ) -> [(name: String, time: Date, icon: String, iqama: Date?)] {
        let result = prayers.filter { $0.name != "Jumu'ah" }
        let isFriday = Calendar.current.component(.weekday, from: date) == 6
        guard isFriday else { return result }

        return result.map { prayer in
            prayer.name == "Dhuhr"
                ? ("Jumu'ah", prayer.time, iconForPrayer("Jumu'ah"), prayer.iqama)
                : prayer
        }
    }

    private func resolveIqamaDate(raw: String, prayerTime: Date, dayStart: Date) -> Date? {
        let trimmed = raw.trimmingCharacters(in: .whitespaces)
        if trimmed.hasPrefix("+"), let minutes = Int(trimmed.dropFirst()) {
            return prayerTime.addingTimeInterval(Double(minutes) * 60)
        }
        let parts = trimmed.split(separator: ":").compactMap { Int($0) }
        guard parts.count >= 2 else {
            if let minutes = Int(trimmed) {
                return prayerTime.addingTimeInterval(Double(minutes) * 60)
            }
            return nil
        }
        return Calendar.current.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: dayStart)
    }

    private func legacyDayPrayers(slug: String) -> [(name: String, time: Date, icon: String, iqama: Date?)]? {
        guard let defaults = UserDefaults(suiteName: suiteName),
              let cacheData = defaults.data(forKey: AppConstants.Keys.prayersCacheWidget),
              let cache = try? JSONDecoder().decode([String: [[String: String]]].self, from: cacheData),
              let prayerDicts = cache[slug],
              !prayerDicts.isEmpty else { return nil }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        let parsed: [(name: String, time: Date, icon: String, iqama: Date?)] = prayerDicts.compactMap { dict in
            guard let name = dict["name"],
                  let timeStr = dict["time"] else { return nil }
            let parts = timeStr.split(separator: ":").compactMap { Int($0) }
            guard parts.count >= 2,
                  let date = calendar.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: today) else { return nil }
            var iqamaDate: Date?
            if let iqamaStr = dict["iqama"] {
                let iqParts = iqamaStr.split(separator: ":").compactMap { Int($0) }
                if iqParts.count >= 2 {
                    iqamaDate = calendar.date(bySettingHour: iqParts[0], minute: iqParts[1], second: 0, of: today)
                }
            }
            return (name: name, time: date, icon: iconForPrayer(name), iqama: iqamaDate)
        }.filter { isSalat($0.name) }

        let normalized = normalizedForDisplay(parsed, on: today)
        return normalized.isEmpty ? nil : normalized
    }

    private func makeEntry(
        at moment: Date,
        mosqueName: String,
        dayPrayers: [(name: String, time: Date, icon: String, iqama: Date?)],
        tomorrowFajr: Date?,
        hijriDate: String
    ) -> PrayerWidgetEntry? {
        if let next = dayPrayers.first(where: { $0.time > moment }) {
            return PrayerWidgetEntry(
                date: moment,
                mosqueName: mosqueName,
                prayerName: next.name,
                prayerTime: next.time,
                prayerIcon: next.icon,
                state: .prayer,
                hijriDate: hijriDate,
                dailyPrayers: dayPrayers,
                nextIqama: next.iqama
            )
        }

        guard let tomorrowFajr else { return nil }
        return PrayerWidgetEntry(
            date: moment,
            mosqueName: mosqueName,
            prayerName: "Fajr",
            prayerTime: tomorrowFajr,
            prayerIcon: "moon.haze.fill",
            state: .prayer,
            hijriDate: hijriDate,
            dailyPrayers: dayPrayers,
            nextIqama: nil
        )
    }

    private func hijriString(for date: Date) -> String {
        let hijriCalendar = Calendar(identifier: .islamicUmmAlQura)
        let formatter = DateFormatter()
        formatter.calendar = hijriCalendar
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "dd MMMM yyyy"
        return formatter.string(from: HijriDateHelper.adjusted(date))
    }

    private func buildSingleEntry() -> PrayerWidgetEntry? {
        guard let mosque = resolveMosque(),
              let prayers = dayPrayers(on: Date(), slug: mosque.slug) ?? legacyDayPrayers(slug: mosque.slug) else {
            return nil
        }
        let tomorrowFajr = prayers.first(where: { $0.name == "Fajr" }).flatMap {
            Calendar.current.date(byAdding: .day, value: 1, to: $0.time)
        }
        return makeEntry(
            at: Date(),
            mosqueName: mosque.displayName,
            dayPrayers: prayers,
            tomorrowFajr: tomorrowFajr,
            hijriDate: hijriString(for: Date())
        )
    }

    private func emptyEntry() -> PrayerWidgetEntry {
        PrayerWidgetEntry(
            date: Date(),
            mosqueName: "",
            prayerName: "",
            prayerTime: Date(),
            prayerIcon: "",
            state: .noMosque,
            hijriDate: "",
            dailyPrayers: [],
            nextIqama: nil
        )
    }

    private func isSalat(_ name: String) -> Bool {
        switch name {
        case "Fajr", "Dhuhr", "Asr", "Maghrib", "Isha", "Jumu'ah":
            return true
        default:
            return false
        }
    }

    private func iconForPrayer(_ name: String) -> String {
        switch name {
        case "Fajr": return "moon.haze.fill"
        case "Sunrise": return "sunrise.fill"
        case "Dhuhr": return "sun.max.fill"
        case "Asr": return "sun.haze.fill"
        case "Maghrib": return "sunset.fill"
        case "Isha": return "moon.stars.fill"
        case "Jumu'ah": return "star.fill"
        default: return "clock.fill"
        }
    }

}

struct WidgetSavedMosque: Codable {
    let id: UUID
    let name: String
    let slug: String
    let localisation: String?
    let addedDate: Date
}

private enum WidgetTheme {
    static var current: String {
        UserDefaults(suiteName: AppConstants.appGroupSuiteName)?.string(forKey: "selectedAppTheme") ?? "emerald"
    }

    static var gradient: [(Double, Double, Double)] {
        switch current {
        case "gold": return [(0.25, 0.18, 0.06), (0.15, 0.10, 0.03), (0.10, 0.07, 0.02)]
        case "ruby": return [(0.25, 0.08, 0.08), (0.15, 0.04, 0.04), (0.10, 0.03, 0.03)]
        case "ocean": return [(0.07, 0.15, 0.27), (0.03, 0.09, 0.18), (0.02, 0.06, 0.12)]
        case "amethyst": return [(0.16, 0.10, 0.25), (0.09, 0.06, 0.16), (0.06, 0.04, 0.10)]
        case "midnight": return [(0.10, 0.12, 0.20), (0.06, 0.07, 0.13), (0.04, 0.05, 0.09)]
        case "rose": return [(0.25, 0.10, 0.14), (0.15, 0.06, 0.08), (0.10, 0.04, 0.05)]
        case "slate": return [(0.14, 0.17, 0.20), (0.08, 0.10, 0.13), (0.05, 0.07, 0.09)]
        default: return [(0.07, 0.23, 0.17), (0.04, 0.13, 0.09), (0.03, 0.08, 0.06)]
        }
    }

    static var accentLight: Color {
        switch current {
        case "gold": return Color(red: 0.83, green: 0.66, blue: 0.29)
        case "ruby": return Color(red: 0.88, green: 0.32, blue: 0.32)
        case "ocean": return Color(red: 0.30, green: 0.60, blue: 0.86)
        case "amethyst": return Color(red: 0.61, green: 0.49, blue: 0.78)
        case "midnight": return Color(red: 0.35, green: 0.48, blue: 0.67)
        case "rose": return Color(red: 0.85, green: 0.48, blue: 0.54)
        case "slate": return Color(red: 0.48, green: 0.55, blue: 0.61)
        default: return Color(red: 0.26, green: 0.58, blue: 0.42)
        }
    }

    static var accentDark: Color {
        switch current {
        case "gold": return Color(red: 0.72, green: 0.53, blue: 0.18)
        case "ruby": return Color(red: 0.72, green: 0.23, blue: 0.23)
        case "ocean": return Color(red: 0.17, green: 0.42, blue: 0.69)
        case "amethyst": return Color(red: 0.48, green: 0.37, blue: 0.65)
        case "midnight": return Color(red: 0.23, green: 0.29, blue: 0.42)
        case "rose": return Color(red: 0.72, green: 0.35, blue: 0.42)
        case "slate": return Color(red: 0.35, green: 0.42, blue: 0.48)
        default: return Color(red: 0.16, green: 0.42, blue: 0.31)
        }
    }
}

struct WidgetGradient: View {
    var body: some View {
        let rgb = WidgetTheme.gradient
        LinearGradient(
            colors: [
                Color(red: rgb[0].0, green: rgb[0].1, blue: rgb[0].2),
                Color(red: rgb[1].0, green: rgb[1].1, blue: rgb[1].2),
                Color(red: rgb[2].0, green: rgb[2].1, blue: rgb[2].2)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

private let goldColor = Color(red: 0.89, green: 0.73, blue: 0.51)
private let goldDark = Color(red: 0.87, green: 0.69, blue: 0.45)

struct GharWidgetEntryView: View {
    var entry: PrayerWidgetEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        Group {
            switch entry.state {
            case .placeholder:
                prayerContent
                    .redacted(reason: .placeholder)
            case .noMosque:
                emptyStateContent
            case .prayer:
                prayerContent
            }
        }
    }

    @ViewBuilder
    private var prayerContent: some View {
        switch family {
        case .systemSmall:
            smallPrayerContent
        case .systemMedium:
            mediumPrayerContent
        case .accessoryCircular:
            accessoryCircularContent
        case .accessoryRectangular:
            accessoryRectangularContent
        case .accessoryInline:
            accessoryInlineContent
        default:
            smallPrayerContent
        }
    }

    private var emptyStateContent: some View {
        VStack(spacing: 8) {
            Image(systemName: "mosque.fill")
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(goldColor.opacity(0.7))

            Text("Ghar")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            Text("Open the app and\nadd a mosque")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.5))
                .multilineTextAlignment(.center)
                .lineSpacing(2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var accessoryCircularContent: some View {
        VStack(spacing: 1) {
            Text(entry.prayerName.uppercased())
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(entry.prayerTime, style: .timer)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .multilineTextAlignment(.center)
            Image(systemName: entry.prayerIcon)
                .font(.system(size: 12, weight: .semibold))
        }
    }

    private var accessoryRectangularContent: some View {
        VStack(spacing: 2) {
            HStack(spacing: 0) {
                Text(entry.prayerName)
                    .font(.system(size: 13, weight: .bold, design: .rounded))

                Spacer()

                Text(formatTime(entry.prayerTime))
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
            }

            HStack(spacing: 0) {
                Text(entry.mosqueName)
                    .font(.system(size: 8, weight: .medium, design: .rounded))
                    .opacity(0.35)
                    .lineLimit(1)

                Spacer()

                if let iqama = entry.nextIqama {
                    Text("+\(iqamaMinutes(prayer: entry.prayerTime, iqama: iqama))")
                        .font(.system(size: 9, weight: .semibold, design: .rounded))
                        .opacity(0.5)
                }
            }

            HStack(spacing: 0) {
                ForEach(entry.dailyPrayers, id: \.name) { prayer in
                    let isNext = prayer.name == entry.prayerName
                    let isPassed = prayer.time < entry.date && !isNext

                    VStack(spacing: 0) {
                        Text(prayer.name)
                            .font(.system(size: 7, weight: isNext ? .bold : .regular, design: .rounded))
                            .minimumScaleFactor(0.8)
                            .lineLimit(1)
                        Text(formatTime(prayer.time))
                            .font(.system(size: 8, weight: isNext ? .bold : .regular, design: .monospaced))
                    }
                    .opacity(isPassed ? 0.25 : (isNext ? 1.0 : 0.55))
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private func lockPrayerShort(_ name: String) -> String {
        switch name {
        case "Fajr": return "Faj"
        case "Dhuhr": return "Dhr"
        case "Asr": return "Asr"
        case "Maghrib": return "Mag"
        case "Isha": return "Ish"
        case "Jumu'ah": return "Jum"
        default: return String(name.prefix(3))
        }
    }

    private var accessoryInlineContent: some View {
        HStack(spacing: 4) {
            Image(systemName: entry.prayerIcon)
            Text(entry.prayerName)
            Text(entry.prayerTime, style: .timer)
        }
    }

    private var smallPrayerContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Image(systemName: "mappin.circle.fill")
                        .font(.system(size: 10, weight: .semibold))
                    Text(entry.mosqueName)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                }
                .foregroundStyle(Color.white.opacity(0.8))
                
                Text(entry.hijriDate)
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .foregroundStyle(goldColor.opacity(0.9))
                    .padding(.leading, 14)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            Spacer()
            
            VStack(alignment: .center, spacing: 6) {
                ZStack {
                    Circle()
                        .strokeBorder(Color.white.opacity(0.1), lineWidth: 3)
                        .frame(width: 48, height: 48)
                    
                    Circle()
                        .trim(from: 0, to: 0.75)
                        .stroke(
                            LinearGradient(colors: [goldColor, goldDark], startPoint: .top, endPoint: .bottom),
                            style: StrokeStyle(lineWidth: 3, lineCap: .round)
                        )
                        .frame(width: 48, height: 48)
                        .rotationEffect(.degrees(-90))
                    
                    Image(systemName: entry.prayerIcon)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(
                            LinearGradient(colors: [goldColor, goldDark], startPoint: .top, endPoint: .bottom)
                        )
                }
                
                VStack(alignment: .center, spacing: 2) {
                    Text(entry.prayerName.uppercased())
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .tracking(1)
                        .foregroundStyle(.white)

                    Text(entry.prayerTime, style: .timer)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(goldColor)
                        .multilineTextAlignment(.center)

                    if let iqama = entry.nextIqama {
                        Text("Iqama \(formatTime(iqama))")
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.5))
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .center)

            Spacer()
        }
        .padding(14)
    }

    private var mediumPrayerContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                Image(systemName: "mappin.circle.fill")
                    .font(.system(size: 11, weight: .semibold))
                Text(entry.mosqueName)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .lineLimit(1)
            }
            .foregroundStyle(Color.white.opacity(0.8))
            .frame(maxWidth: .infinity, alignment: .leading)
            
            HStack(alignment: .center, spacing: 16) {
                VStack(alignment: .center, spacing: 6) {
                    Text(entry.hijriDate)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(goldColor.opacity(0.9))
                        .padding(.bottom, 2)
                    
                    ZStack(alignment: .center) {
                        Circle()
                            .fill(Color.white.opacity(0.05))
                            .frame(width: 44, height: 44)
                        
                        Image(systemName: entry.prayerIcon)
                            .font(.system(size: 20, weight: .medium))
                            .foregroundStyle(LinearGradient(colors: [goldColor, goldDark], startPoint: .top, endPoint: .bottom))
                    }
                    
                    VStack(alignment: .center, spacing: 2) {
                        Text(entry.prayerName.uppercased())
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .tracking(1)
                            .foregroundStyle(.white)

                        Text(entry.prayerTime, style: .timer)
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundStyle(goldColor)
                            .multilineTextAlignment(.center)

                        if let iqama = entry.nextIqama {
                            Text("Iqama \(formatTime(iqama))")
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.5))
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                
                if !entry.dailyPrayers.isEmpty {
                    VStack(spacing: 8) {
                        ForEach(entry.dailyPrayers, id: \.name) { prayer in
                            let isNext = prayer.name == entry.prayerName
                            let isPassed = prayer.time < entry.date && !isNext
                            
                            HStack {
                                Image(systemName: prayer.icon)
                                    .font(.system(size: 10, weight: isNext ? .bold : .medium))
                                    .foregroundStyle(isNext ? goldColor : (isPassed ? Color.white.opacity(0.3) : Color.white.opacity(0.7)))
                                    .frame(width: 18, alignment: .center)

                                Text(prayer.name)
                                    .font(.system(size: 12, weight: isNext ? .bold : .medium, design: .rounded))
                                    .foregroundStyle(isNext ? .white : (isPassed ? Color.white.opacity(0.3) : Color.white.opacity(0.7)))

                                Spacer()

                                HStack(spacing: 3) {
                                    Text(formatTime(prayer.time))
                                        .font(.system(size: 11, weight: isNext ? .bold : .medium, design: .monospaced)) // Taille réduite de 12 à 11
                                        .foregroundStyle(isNext ? goldColor : (isPassed ? Color.white.opacity(0.3) : Color.white.opacity(0.7)))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)

                                    if let iqama = prayer.iqama {
                                        Text(iqamaOffset(prayer: prayer.time, iqama: iqama))
                                            .font(.system(size: 9, weight: .medium, design: .rounded))
                                            .foregroundStyle(isPassed ? Color.white.opacity(0.2) : goldColor.opacity(0.6))
                                            .lineLimit(1)
                                            .minimumScaleFactor(0.8)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.trailing, 4)
                    .frame(width: 140)
                }
            }
            .frame(maxHeight: .infinity)
        }
        .padding(16)
    }

    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    private func iqamaOffset(prayer: Date, iqama: Date) -> String {
        let minutes = Int(iqama.timeIntervalSince(prayer) / 60)
        return minutes > 0 ? "+\(minutes)" : ""
    }

    private func iqamaMinutes(prayer: Date, iqama: Date) -> Int {
        max(0, Int(iqama.timeIntervalSince(prayer) / 60))
    }
}

@main
struct GharWidgetBundle: WidgetBundle {
    var body: some Widget {
        GharWidget()
        GharHadithWidget()
#if canImport(ActivityKit)
        PrayerLiveActivity()
#endif
    }
}

struct GharWidget: Widget {
    let kind: String = "GharWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PrayerTimelineProvider()) { entry in
            GharWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    WidgetGradient()
                }
        }
        .configurationDisplayName("Prayer Times")
        .description("Shows the next prayer time with a live countdown.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

#Preview(as: .systemMedium) {
    GharWidget()
} timeline: {
    PrayerWidgetEntry(
        date: Date(),
        mosqueName: "Mosquée As-Salam",
        prayerName: "Isha",
        prayerTime: Date().addingTimeInterval(5400),
        prayerIcon: "moon.stars.fill",
        state: .prayer,
        hijriDate: "12 Ramadan 1445",
        dailyPrayers: [
            ("Fajr", Date().addingTimeInterval(-7200), "moon.haze.fill", nil),
            ("Dhuhr", Date().addingTimeInterval(-3600), "sun.max.fill", nil),
            ("Asr", Date().addingTimeInterval(-1800), "sun.haze.fill", nil),
            ("Maghrib", Date().addingTimeInterval(-900), "sunset.fill", nil),
            ("Isha", Date().addingTimeInterval(5400), "moon.stars.fill", Date().addingTimeInterval(5820))
        ],
        nextIqama: Date().addingTimeInterval(5820)
    )
    PrayerWidgetEntry(
        date: Date(),
        mosqueName: "",
        prayerName: "",
        prayerTime: Date(),
        prayerIcon: "",
        state: .noMosque,
        hijriDate: "",
        dailyPrayers: [],
        nextIqama: nil
    )
}
