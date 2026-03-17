import Foundation
import SwiftUI
import CoreLocation
import WidgetKit
#if canImport(ActivityKit)
import ActivityKit
#endif

@Observable
final class PrayerTimesViewModel {
    var prayers: [PrayerEntry] = []
    var nextPrayerIndex: Int?
    var countdownSeconds: TimeInterval = 0
    var mosqueName: String = ""
    var mosqueAddress: String = ""
    var jumuaTime: String?
    var jumuaTime2: String?
    var aidPrayerTime: String?
    var aidPrayerTime2: String?
    var isLoading = false
    var errorMessage: String?
    var notificationStates: [String: Bool] = [:]
    var isShowingTomorrowSchedule = false

    var savedMosques: [SavedMosque] = [] {
        didSet { persistSavedMosques() }
    }
    var currentMosqueIndex: Int = 0 {
        didSet { AppGroup.shared.set(currentMosqueIndex, forKey: AppConstants.Keys.currentMosqueIndex) }
    }

    var prayersCache: [String: [PrayerEntry]] = [:]
    var mosqueNamesCache: [String: String] = [:]
    var mosqueAddressesCache: [String: String] = [:]

    var searchResults: [MosqueSearchResult] = []
    var isSearching = false
    var searchError: String?
    var hasSearched = false

    private let service = MawaqitService.shared
    private let locationManager = LocationManager.shared
    private let notificationManager = NotificationManager.shared
    private var countdownTimer: Timer?
    private var cacheDate: Date?
    private var tomorrowFajrTime: Date?
    private var tomorrowFajrCache: [String: Date] = [:]
    private var tomorrowTimesCache: [String: [String]] = [:]
    private var aidPrayerTimeCache: [String: String] = [:]
    private var aidPrayerTime2Cache: [String: String] = [:]

#if canImport(ActivityKit)
    private var prayerActivity: Activity<PrayerAttributes>?
    private var isShowingItsTime = false
#endif

    private static let savedMosquesKey = "savedMosquesData"
    private static let currentMosqueIndexKey = "currentMosqueIndex"

    init() {
        loadSavedMosques()
        let savedIndex = AppGroup.shared.integer(forKey: AppConstants.Keys.currentMosqueIndex)
        currentMosqueIndex = max(0, min(savedIndex, max(0, savedMosques.count - 1)))

        migrateIfNeeded()
        if let mosque = currentMosque {
            mosqueName = mosque.name
        }

        setupLifecycleObservers()
    }

    private func setupLifecycleObservers() {
        NotificationCenter.default.addObserver(
            forName: UIApplication.didEnterBackgroundNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.scheduleBackgroundTaskForNextPrayer()
        }

        NotificationCenter.default.addObserver(
            forName: UIApplication.willEnterForegroundNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.startCountdown()
        }
    }

    private func scheduleBackgroundTaskForNextPrayer() {
        #if canImport(ActivityKit)
        guard let prayer = nextPrayer, prayerActivity != nil else { return }
        let timeRemaining = prayer.time.timeIntervalSinceNow

        guard timeRemaining > 0 && timeRemaining < 480 else { return }

        var bgTask: UIBackgroundTaskIdentifier = .invalid
        bgTask = UIApplication.shared.beginBackgroundTask(withName: "PrayerTimeUpdate") {
            UIApplication.shared.endBackgroundTask(bgTask)
        }

        Task.detached { [weak self] in
            let sleepNanoseconds = UInt64(max(0, timeRemaining - 1) * 1_000_000_000)
            try? await Task.sleep(nanoseconds: sleepNanoseconds)

            await MainActor.run {
                if let self = self {
                    self.updateCountdownState()
                }
            }

            try? await Task.sleep(nanoseconds: 35_000_000_000)

            UIApplication.shared.endBackgroundTask(bgTask)
        }
        #endif
    }

    var hasSelectedMosque: Bool {
        !savedMosques.isEmpty
    }

    var selectedMosqueName: String {
        currentMosque?.name ?? ""
    }

    var currentMosque: SavedMosque? {
        guard currentMosqueIndex >= 0, currentMosqueIndex < savedMosques.count else { return nil }
        return savedMosques[currentMosqueIndex]
    }

    var displayMosqueName: String {
        let name = mosqueName
        guard !name.isEmpty else { return name }
        guard nameIsArabic(name) else { return name }
        return translateArabicName(name)
    }

    func nameIsArabic(_ text: String) -> Bool {
        let letters = text.unicodeScalars.filter { CharacterSet.letters.contains($0) }
        guard !letters.isEmpty else { return false }
        let arabicCount = letters.filter { scalar in
            (0x0600...0x06FF).contains(scalar.value) ||
            (0x0750...0x077F).contains(scalar.value) ||
            (0xFB50...0xFDFF).contains(scalar.value) ||
            (0xFE70...0xFEFF).contains(scalar.value)
        }.count
        return Double(arabicCount) / Double(letters.count) > 0.5
    }

    func translateArabicName(_ name: String) -> String {
        let tokens = name.components(separatedBy: " ")
        var result: [String] = []

        for token in tokens {
            let trimmed = token.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }

            if trimmed == "-" || trimmed == "–" || trimmed == "—" {
                result.append("-")
            } else if let translation = Self.mosqueNameDictionary[trimmed] {
                result.append(translation)
            } else if !nameIsArabic(trimmed) {
                result.append(trimmed)
            } else if trimmed.hasPrefix("ال") && trimmed.count > 2 {
                let base = String(trimmed.dropFirst(2))
                if let baseTrans = Self.mosqueNameDictionary[base] {
                    result.append("Al-\(baseTrans)")
                } else {
                    result.append(transliterateWord(trimmed))
                }
            } else {
                result.append(transliterateWord(trimmed))
            }
        }

        return result.joined(separator: " ")
    }

    private func transliterateWord(_ word: String) -> String {
        var input = word
        var prefix = ""

        if input.hasPrefix("ال") && input.count > 2 {
            prefix = "Al-"
            input = String(input.dropFirst(2))
        }

        var out = ""
        for char in input {
            if let latin = Self.arabicCharMap[char] {
                out += latin
            } else if !char.isWhitespace {
                out += String(char)
            }
        }

        guard !out.isEmpty else { return word }
        return prefix + String(out.prefix(1)).uppercased() + String(out.dropFirst())
    }

    var nextPrayer: PrayerEntry? {
        guard let index = nextPrayerIndex, index < prayers.count else { return nil }
        return prayers[index]
    }

    var currentPrayer: PrayerEntry? {
        prayers.first(where: { $0.isCurrent })
    }

    var formattedCountdown: String {
        let total = Int(max(0, countdownSeconds))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60

        if hours > 0 {
            return String(format: "%dh %02dm %02ds", hours, minutes, seconds)
        } else if minutes > 0 {
            return String(format: "%dm %02ds", minutes, seconds)
        }
        return String(format: "%ds", seconds)
    }

    var isFriday: Bool {
        Calendar.current.component(.weekday, from: Date()) == 6
    }

    func loadPrayerTimes() {
        guard let mosque = currentMosque else { return }
        let slug = mosque.slug

        invalidateCacheIfNewDay()

        if let cached = prayersCache[slug], !cached.isEmpty {
            prayers = cached
            mosqueName = mosqueNamesCache[slug] ?? mosque.name
            mosqueAddress = mosqueAddressesCache[slug] ?? ""
            tomorrowFajrTime = tomorrowFajrCache[slug]
            aidPrayerTime = aidPrayerTimeCache[slug]
            aidPrayerTime2 = aidPrayerTime2Cache[slug]
            persistPrayersCacheForWidget()
            recalculateNextPrayer()
            startCountdown()
            loadNotificationStates()
            schedulePrayerNotificationsIfNeeded()
            return
        }

        isLoading = true
        errorMessage = nil
        mosqueName = mosque.name

        Task { @MainActor in
            do {
                let confData = try await service.fetchPrayerTimes(slug: slug)
                parsePrayerData(confData, forSlug: slug)
                isLoading = false
                startCountdown()
            } catch {
                errorMessage = error.localizedDescription
                isLoading = false
            }
        }
    }

    func addMosque(name: String, slug: String, localisation: String? = nil) {
        if let existingIndex = savedMosques.firstIndex(where: { $0.slug == slug }) {
            switchToMosque(at: existingIndex)
            return
        }

        guard savedMosques.count < 5 else { return }

        let mosque = SavedMosque(name: name, slug: slug, localisation: localisation)
        savedMosques.append(mosque)
        switchToMosque(at: savedMosques.count - 1)
    }

    func removeMosque(at index: Int) {
        guard index >= 0, index < savedMosques.count else { return }
        let slug = savedMosques[index].slug

        prayersCache.removeValue(forKey: slug)
        mosqueNamesCache.removeValue(forKey: slug)
        mosqueAddressesCache.removeValue(forKey: slug)
        aidPrayerTimeCache.removeValue(forKey: slug)
        aidPrayerTime2Cache.removeValue(forKey: slug)

        savedMosques.remove(at: index)

        if savedMosques.isEmpty {
            stopCountdown()
            prayers = []
            nextPrayerIndex = nil
            countdownSeconds = 0
            mosqueName = ""
            mosqueAddress = ""
            jumuaTime = nil
            jumuaTime2 = nil
            aidPrayerTime = nil
            aidPrayerTime2 = nil
            currentMosqueIndex = 0
            isShowingTomorrowSchedule = false
        } else {
            let newIndex = min(currentMosqueIndex, savedMosques.count - 1)
            switchToMosque(at: newIndex)
        }
    }

    func switchToMosque(at index: Int) {
        guard index >= 0, index < savedMosques.count else { return }
        stopCountdown()
        currentMosqueIndex = index
        loadPrayerTimes()
    }

    func searchNearby() {
        locationManager.requestPermission()
        locationManager.startUpdating()

        isSearching = true
        searchError = nil
        searchResults = []

        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.5))

            guard let location = locationManager.location else {
                searchError = "Could not determine your location"
                isSearching = false
                return
            }

            do {
                let results = try await service.searchMosques(
                    lat: location.coordinate.latitude,
                    lon: location.coordinate.longitude
                )
                searchResults = results
                hasSearched = true
                isSearching = false
            } catch {
                searchError = error.localizedDescription
                isSearching = false
            }
        }
    }

    func searchByText(_ query: String) {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return }

        isSearching = true
        searchError = nil
        searchResults = []

        Task { @MainActor in
            do {
                let results = try await service.searchMosques(query: query)
                searchResults = results
                hasSearched = true
                isSearching = false
            } catch {
                searchError = error.localizedDescription
                isSearching = false
            }
        }
    }

    func clearSearch() {
        searchResults = []
        searchError = nil
        hasSearched = false
    }

    func recalculateLocalPrayers() {
        guard let location = locationManager.location else {
            locationManager.requestPermission()
            locationManager.startUpdating()
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1.5))
                guard let loc = locationManager.location else { return }
                let rawMethod = UserDefaults.standard.string(forKey: "calculationMethod") ?? CalculationMethod.uoif.rawValue
                let method = CalculationMethod(rawValue: rawMethod) ?? .uoif
                let calc = LocalPrayerCalculator(method: method, coordinate: loc.coordinate, date: Date())
                prayers = calc.calculate()
                mosqueName = "Local (\(method.rawValue))"
                mosqueAddress = ""
                recalculateNextPrayer()
                startCountdown()
                schedulePrayerNotificationsIfNeeded()
            }
            return
        }
        let rawMethod = UserDefaults.standard.string(forKey: "calculationMethod") ?? CalculationMethod.uoif.rawValue
        let method = CalculationMethod(rawValue: rawMethod) ?? .uoif
        let calc = LocalPrayerCalculator(method: method, coordinate: location.coordinate, date: Date())
        prayers = calc.calculate()
        mosqueName = "Local (\(method.rawValue))"
        mosqueAddress = ""
        recalculateNextPrayer()
        startCountdown()
        schedulePrayerNotificationsIfNeeded()
    }

    func switchBackToMosque() {
        guard let mosque = currentMosque else { return }
        if let cached = prayersCache[mosque.slug] {
            prayers = cached
            mosqueName = mosqueNamesCache[mosque.slug] ?? mosque.name
            mosqueAddress = mosqueAddressesCache[mosque.slug] ?? ""
            aidPrayerTime = aidPrayerTimeCache[mosque.slug]
            aidPrayerTime2 = aidPrayerTime2Cache[mosque.slug]
            recalculateNextPrayer()
            startCountdown()
            schedulePrayerNotificationsIfNeeded()
        } else {
            loadPrayerTimes()
        }
    }

    func loadLocalPrayerTimesIfNoMosque() {
        guard savedMosques.isEmpty else { return }
        recalculateLocalPrayers()
    }

    func startCountdown() {
        countdownTimer?.invalidate()
        updateCountdownState()

        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            Task { @MainActor in
                self.updateCountdownState()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        countdownTimer = timer
    }

    func stopCountdown() {
        countdownTimer?.invalidate()
        countdownTimer = nil
#if canImport(ActivityKit)
        endLiveActivity()
#endif
    }

    func updateNotifications(isEnabled: Bool) {
        if isEnabled {
            Task { @MainActor in
                do {
                    let authorized = try await notificationManager.requestAuthorization()
                    if authorized {
                        notificationManager.schedulePrayerNotifications(prayers: prayers, mosqueName: displayMosqueName)
                    }
                } catch {}
            }
        } else {
            notificationManager.cancelPrayerNotifications()
        }
    }

    private func schedulePrayerNotificationsIfNeeded() {
        let enabled = AppGroup.shared.bool(forKey: AppConstants.Keys.pushNotificationsEnabled)
        guard enabled, !prayers.isEmpty else { return }
        notificationManager.schedulePrayerNotifications(prayers: prayers, mosqueName: displayMosqueName)
    }

    func toggleNotification(for prayerName: PrayerName) {
        let current = notificationStates[prayerName.rawValue] ?? true
        let newValue = !current
        notificationStates[prayerName.rawValue] = newValue
        notificationManager.setNotificationEnabled(newValue, for: prayerName)
        notificationManager.schedulePrayerNotifications(prayers: prayers, mosqueName: displayMosqueName)
    }

    func isNotificationEnabled(for prayerName: PrayerName) -> Bool {
        notificationStates[prayerName.rawValue] ?? true
    }

    private func updateCountdownState() {
        let now = Date()

        if let currentIdx = prayers.firstIndex(where: { $0.isCurrent }) {
            let elapsed = now.timeIntervalSince(prayers[currentIdx].time)
            if elapsed >= Self.currentPrayerWindow {
                prayers[currentIdx].isCurrent = false
                prayers[currentIdx].isPassed = true
            }
        }

        guard let index = nextPrayerIndex, index < prayers.count else {
            recalculateNextPrayer()
#if canImport(ActivityKit)
            if !isShowingItsTime {
                endLiveActivity()
            }
#endif
            return
        }

        let remaining = prayers[index].time.timeIntervalSince(now)

        if remaining <= 0 {
            let reachedPrayer = prayers[index]
            recalculateNextPrayer()
#if canImport(ActivityKit)
            showItsTimeLiveActivity(for: reachedPrayer)
#endif
        } else {
            countdownSeconds = remaining
#if canImport(ActivityKit)
            if remaining <= 3600 {
                if prayerActivity == nil && !isShowingItsTime {
                    startLiveActivity(for: prayers[index], mosque: displayMosqueName)
                }
            } else {
                if !isShowingItsTime {
                    endLiveActivity()
                }
            }
#endif
        }
    }

    private static let currentPrayerWindow: TimeInterval = 10 * 60

    private func recalculateNextPrayer() {
        let now = Date()

        for i in prayers.indices {
            prayers[i].isPassed = prayers[i].time <= now
            prayers[i].isNext = false
            prayers[i].isCurrent = false
        }

        var currentPrayerIdx: Int?
        for i in prayers.indices.reversed() {
            let elapsed = now.timeIntervalSince(prayers[i].time)
            if prayers[i].name.isSalat && elapsed >= 0 && elapsed < Self.currentPrayerWindow {
                currentPrayerIdx = i
                break
            }
        }

        if let ci = currentPrayerIdx {
            prayers[ci].isCurrent = true
            prayers[ci].isPassed = false
        }

        if let index = prayers.firstIndex(where: { $0.time > now && $0.name.isSalat }) {
            prayers[index].isNext = true
            nextPrayerIndex = index
            countdownSeconds = prayers[index].time.timeIntervalSince(now)
            isShowingTomorrowSchedule = false
        } else if let _ = prayers.firstIndex(where: { $0.name == .fajr }) {
            isShowingTomorrowSchedule = true

            let slug = currentMosque?.slug ?? ""
            let tTimes = tomorrowTimesCache[slug]

            for i in prayers.indices {
                if let times = tTimes, times.count >= 6 {
                    switch prayers[i].name {
                    case .fajr: if let d = parseTomorrowTimeString(times[0]) { prayers[i].time = d }
                    case .sunrise: if let d = parseTomorrowTimeString(times[1]) { prayers[i].time = d }
                    case .dhuhr: if let d = parseTomorrowTimeString(times[2]) { prayers[i].time = d }
                    case .asr: if let d = parseTomorrowTimeString(times[3]) { prayers[i].time = d }
                    case .maghrib: if let d = parseTomorrowTimeString(times[4]) { prayers[i].time = d }
                    case .isha: if let d = parseTomorrowTimeString(times[5]) { prayers[i].time = d }
                    default: prayers[i].time = prayers[i].time.addingTimeInterval(24 * 3600)
                    }
                } else {
                    prayers[i].time = prayers[i].time.addingTimeInterval(24 * 3600)
                }
                prayers[i].isPassed = false
                prayers[i].isNext = false
            }

            if let newFajr = prayers.firstIndex(where: { $0.name == .fajr }) {
                prayers[newFajr].isNext = true
                nextPrayerIndex = newFajr
                countdownSeconds = prayers[newFajr].time.timeIntervalSince(now)
            }
        } else {
            nextPrayerIndex = nil
            countdownSeconds = 0
            isShowingTomorrowSchedule = false
        }
    }

    private func parsePrayerData(_ confData: MawaqitConfData, forSlug slug: String) {
        guard let times = confData.todayTimes, !times.isEmpty else {
            errorMessage = "No prayer time data available"
            return
        }

        if let name = confData.name, !name.isEmpty {
            mosqueName = name
        }

        mosqueAddress = confData.localisation ?? ""
        jumuaTime = confData.jumuaTime
        jumuaTime2 = confData.jumuaTime2
        aidPrayerTime = confData.aidPrayerTime
        aidPrayerTime2 = confData.aidPrayerTime2

        var entries: [PrayerEntry] = []
        let now = Date()
        var fajrDate: Date?

        let iqamaMapping: [PrayerName: Int] = [.fajr: 0, .dhuhr: 1, .asr: 2, .maghrib: 3, .isha: 4]

        if confData.isFromCalendar && times.count >= 6 {
            let mapping: [(Int, PrayerName)] = [
                (0, .fajr), (1, .sunrise), (2, .dhuhr),
                (3, .asr), (4, .maghrib), (5, .isha)
            ]
            for (index, name) in mapping {
                if let date = parseTimeString(times[index]) {
                    if name == .fajr { fajrDate = date }
                    let iqama = resolveIqamaTime(for: name, prayerDate: date, iqamaTimes: confData.iqamaTimes, mapping: iqamaMapping)
                    entries.append(PrayerEntry(name: name, time: date, isNext: false, isPassed: date <= now, iqamaTime: iqama))
                }
            }
        } else if times.count >= 5 {
            let fivePrayers: [PrayerName] = [.fajr, .dhuhr, .asr, .maghrib, .isha]

            for (index, name) in fivePrayers.enumerated() {
                if let date = parseTimeString(times[index]) {
                    if name == .fajr { fajrDate = date }
                    let iqama = resolveIqamaTime(for: name, prayerDate: date, iqamaTimes: confData.iqamaTimes, mapping: iqamaMapping)
                    entries.append(PrayerEntry(name: name, time: date, isNext: false, isPassed: date <= now, iqamaTime: iqama))

                    if name == .fajr, let shuruqStr = confData.shuruq, let shuruqDate = parseTimeString(shuruqStr) {
                        entries.append(PrayerEntry(name: .sunrise, time: shuruqDate, isNext: false, isPassed: shuruqDate <= now))
                    }
                }
            }
        } else if times.count >= 6 {
            let mapping: [(Int, PrayerName)] = [
                (0, .fajr), (1, .sunrise), (2, .dhuhr),
                (3, .asr), (4, .maghrib), (5, .isha)
            ]
            for (index, name) in mapping {
                if let date = parseTimeString(times[index]) {
                    if name == .fajr { fajrDate = date }
                    let iqama = resolveIqamaTime(for: name, prayerDate: date, iqamaTimes: confData.iqamaTimes, mapping: iqamaMapping)
                    entries.append(PrayerEntry(name: name, time: date, isNext: false, isPassed: date <= now, iqamaTime: iqama))
                }
            }
        }

        if confData.imsakNbMinBeforeFajr > 0, let fajr = fajrDate {
            let imsakDate = fajr.addingTimeInterval(-Double(confData.imsakNbMinBeforeFajr) * 60)
            entries.insert(
                PrayerEntry(name: .imsak, time: imsakDate, isNext: false, isPassed: imsakDate <= now),
                at: 0
            )
        }

        if isFriday, let jumuaStr = confData.jumuaTime, let jumuaDate = parseTimeString(jumuaStr) {
            if let dhuhrIdx = entries.firstIndex(where: { $0.name == .dhuhr }) {
                let insertIdx = entries.index(after: dhuhrIdx)
                entries.insert(
                    PrayerEntry(name: .jumua, time: jumuaDate, isNext: false, isPassed: jumuaDate <= now),
                    at: insertIdx
                )
            } else {
                entries.append(PrayerEntry(name: .jumua, time: jumuaDate, isNext: false, isPassed: jumuaDate <= now))
            }
        }

        prayers = entries
        prayersCache[slug] = entries
        mosqueNamesCache[slug] = mosqueName
        mosqueAddressesCache[slug] = mosqueAddress

        if let aid = confData.aidPrayerTime {
            aidPrayerTimeCache[slug] = aid
        } else {
            aidPrayerTimeCache.removeValue(forKey: slug)
        }
        if let aid2 = confData.aidPrayerTime2 {
            aidPrayerTime2Cache[slug] = aid2
        } else {
            aidPrayerTime2Cache.removeValue(forKey: slug)
        }

        if let tmrwTimes = confData.tomorrowTimes {
            tomorrowTimesCache[slug] = tmrwTimes
        }

        persistPrayersCacheForWidget()
        loadNotificationStates()
        recalculateNextPrayer()
        schedulePrayerNotificationsIfNeeded()
    }

    private func loadNotificationStates() {
        for prayer in prayers where prayer.name.isSalat {
            notificationStates[prayer.name.rawValue] = notificationManager.isNotificationEnabled(for: prayer.name)
        }
    }

    private func resolveIqamaTime(for prayer: PrayerName, prayerDate: Date, iqamaTimes: [String]?, mapping: [PrayerName: Int]) -> Date? {
        guard let iqamas = iqamaTimes, let idx = mapping[prayer], idx < iqamas.count else { return nil }
        let raw = iqamas[idx]
        if raw.hasPrefix("+"), let minutes = Int(raw.dropFirst()) {
            return minutes > 0 ? prayerDate.addingTimeInterval(Double(minutes) * 60) : nil
        }
        return parseTimeString(raw)
    }

    private func parseTimeString(_ timeStr: String) -> Date? {
        let parts = timeStr.split(separator: ":").compactMap { Int($0) }
        guard parts.count >= 2 else { return nil }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return calendar.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: today)
    }

    private func parseTomorrowTimeString(_ timeStr: String) -> Date? {
        let parts = timeStr.split(separator: ":").compactMap { Int($0) }
        guard parts.count >= 2 else { return nil }
        let calendar = Calendar.current
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: Date())) else { return nil }
        return calendar.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: tomorrow)
    }

    private func persistSavedMosques() {
        guard let data = try? JSONEncoder().encode(savedMosques) else { return }
        AppGroup.shared.set(data, forKey: AppConstants.Keys.savedMosquesData)
    }

    private func loadSavedMosques() {
        guard let data = AppGroup.shared.data(forKey: AppConstants.Keys.savedMosquesData),
              let mosques = try? JSONDecoder().decode([SavedMosque].self, from: data) else { return }
        savedMosques = mosques
    }

    private func migrateIfNeeded() {
        let oldSlug = UserDefaults.standard.string(forKey: AppConstants.Keys.selectedMosqueSlug) ?? ""
        let oldName = UserDefaults.standard.string(forKey: AppConstants.Keys.selectedMosqueName) ?? ""
        guard !oldSlug.isEmpty, savedMosques.isEmpty else { return }

        let migrated = SavedMosque(name: oldName, slug: oldSlug)
        savedMosques = [migrated]
        currentMosqueIndex = 0

        UserDefaults.standard.removeObject(forKey: AppConstants.Keys.selectedMosqueSlug)
        UserDefaults.standard.removeObject(forKey: AppConstants.Keys.selectedMosqueName)
    }

    private func persistPrayersCacheForWidget() {
        var serializable: [String: [[String: String]]] = [:]
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"

        for (slug, entries) in prayersCache {
            serializable[slug] = entries.map { entry in
                var dict = [
                    "name": entry.name.rawValue,
                    "time": formatter.string(from: entry.time)
                ]
                if let iqama = entry.iqamaTime {
                    dict["iqama"] = formatter.string(from: iqama)
                }
                return dict
            }
        }

        guard let data = try? JSONEncoder().encode(serializable) else { return }
        AppGroup.shared.set(data, forKey: AppConstants.Keys.prayersCacheWidget)

        if let name = mosqueNamesCache[currentMosque?.slug ?? ""] {
            AppGroup.shared.set(name, forKey: AppConstants.Keys.currentMosqueName)
        }

        WidgetCenter.shared.reloadAllTimelines()
    }

    private func invalidateCacheIfNewDay() {
        let today = Calendar.current.startOfDay(for: Date())
        if let cached = cacheDate, cached < today {
            prayersCache.removeAll()
            mosqueNamesCache.removeAll()
            mosqueAddressesCache.removeAll()
            tomorrowTimesCache.removeAll()
        }
        cacheDate = today
    }

    private static let mosqueNameDictionary: [String: String] = [
        "مسجد": "Mosque", "المسجد": "Mosque",
        "جامع": "Jami", "الجامع": "Al-Jami",
        "مصلى": "Mussalla", "المصلى": "Mussalla",
        "مركز": "Center", "المركز": "Center",
        "إسلامي": "Islamic", "الإسلامي": "Islamic",

        "أبو": "Abu", "أبي": "Abu",
        "ابن": "Ibn", "بن": "Ben", "آل": "Al",
        "عبد": "Abd", "عبدالله": "Abdallah", "عبدالرحمن": "Abderrahman",

        "محمد": "Mohammed", "أحمد": "Ahmed", "إبراهيم": "Ibrahim",
        "عمر": "Omar", "عثمان": "Othman", "علي": "Ali",
        "خالد": "Khalid", "بلال": "Bilal", "بكر": "Bakr",
        "حسن": "Hassan", "حسين": "Hussein",
        "عيسى": "Issa", "موسى": "Moussa",
        "يوسف": "Youssef", "سليمان": "Suleiman",
        "يحيى": "Yahya", "زكريا": "Zakaria",
        "طارق": "Tarik", "أنس": "Anas",
        "حمزة": "Hamza", "معاذ": "Mouadh",
        "أسامة": "Oussama", "صالح": "Saleh",
        "نوح": "Nouh", "داود": "Daoud",
        "هارون": "Haroun", "آدم": "Adam",
        "إسماعيل": "Ismail", "عائشة": "Aicha",
        "فاطمة": "Fatima", "خديجة": "Khadija",
        "مريم": "Mariam", "سعد": "Saad",
        "سعيد": "Said", "ماعز": "Maaz",
        "أويس": "Owais", "عامر": "Amir",

        "الله": "Allah", "الرحمن": "Ar-Rahman",
        "الرحمة": "Ar-Rahma", "الرحيم": "Ar-Rahim",
        "النور": "An-Nour", "السلام": "As-Salam",
        "الإيمان": "Al-Iman", "الإسلام": "Al-Islam",
        "الهدى": "Al-Houda", "التوحيد": "At-Tawhid",
        "التقوى": "At-Taqwa", "الفتح": "Al-Fath",
        "الفلاح": "Al-Falah", "الإحسان": "Al-Ihsan",
        "البركة": "Al-Baraka", "الحكمة": "Al-Hikma",
        "الخير": "Al-Khayr", "الكبير": "Al-Kabir",
        "العظيم": "Al-Azim", "الشفاء": "Ash-Shifa",
        "الصديق": "As-Siddiq", "الفاروق": "Al-Farouq",
        "الأكبر": "Al-Akbar", "الأنصار": "Al-Ansar",
        "المهاجرين": "Al-Mouhajirine", "الصحابة": "As-Sahaba",
        "الأمين": "Al-Amin", "العزيز": "Al-Aziz",
        "القدس": "Al-Quds", "الأقصى": "Al-Aqsa",
        "المدينة": "Al-Madina", "التوبة": "At-Tawba",

        "و": "Wa",
    ]

    private static let arabicCharMap: [Character: String] = [
        "ا": "a", "أ": "a", "إ": "i", "آ": "a", "ء": "",
        "ب": "b", "ت": "t", "ث": "th", "ج": "j",
        "ح": "h", "خ": "kh", "د": "d", "ذ": "dh",
        "ر": "r", "ز": "z", "س": "s", "ش": "sh",
        "ص": "s", "ض": "d", "ط": "t", "ظ": "dh",
        "ع": "a", "غ": "gh", "ف": "f", "ق": "q",
        "ك": "k", "ل": "l", "م": "m", "ن": "n",
        "ه": "h", "و": "ou", "ي": "i", "ى": "a",
        "ة": "a", "ئ": "i", "ؤ": "ou",
    ]

#if canImport(ActivityKit)
    func startLiveActivity(for prayer: PrayerEntry, mosque: String) {
        let timeRemaining = prayer.time.timeIntervalSinceNow
        guard timeRemaining > 0 && timeRemaining <= 3600 else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        guard prayerActivity == nil else { return }

        let attributes = PrayerAttributes(mosqueName: mosque)
        let state = PrayerAttributes.ContentState(prayerName: prayer.name.rawValue, prayerIcon: prayer.name.icon, targetDate: prayer.time)

        do {
            if #available(iOS 16.2, *) {
                prayerActivity = try Activity.request(attributes: attributes, content: ActivityContent(state: state, staleDate: prayer.time), pushType: nil)
            } else {
                prayerActivity = try Activity.request(attributes: attributes, contentState: state, pushType: nil)
            }
        } catch {}
    }

    func updateLiveActivity(for prayer: PrayerEntry) {
        guard let activity = prayerActivity else { return }
        let state = PrayerAttributes.ContentState(prayerName: prayer.name.rawValue, prayerIcon: prayer.name.icon, targetDate: prayer.time)
        Task {
            if #available(iOS 16.2, *) {
                await activity.update(ActivityContent(state: state, staleDate: prayer.time))
            } else {
                await activity.update(using: state)
            }
        }
    }

    func showItsTimeLiveActivity(for prayer: PrayerEntry) {
        guard let activity = prayerActivity, !isShowingItsTime else { return }

        isShowingItsTime = true
        let state = PrayerAttributes.ContentState(
            prayerName: prayer.name.rawValue,
            prayerIcon: prayer.name.icon,
            targetDate: prayer.time,
            isTime: true
        )

        Task {
            if #available(iOS 16.2, *) {
                let alertConfig = AlertConfiguration(
                    title: LocalizedStringResource("It's time: \(prayer.name.rawValue.uppercased())"),
                    body: LocalizedStringResource("Time to pray at \(displayMosqueName)."),
                    sound: .default
                )
                await activity.update(
                    ActivityContent(state: state, staleDate: nil, relevanceScore: 100),
                    alertConfiguration: alertConfig
                )
            } else {
                await activity.update(using: state)
            }

            let content = UNMutableNotificationContent()
            content.title = "It's time: \(prayer.name.rawValue.uppercased())"
            content.body = "Time to pray at \(displayMosqueName)."
            content.sound = .default

            let request = UNNotificationRequest(identifier: "its_time_\(prayer.name.rawValue)", content: content, trigger: nil)
            try? await UNUserNotificationCenter.current().add(request)

            var bgTask: UIBackgroundTaskIdentifier = .invalid
            bgTask = UIApplication.shared.beginBackgroundTask(withName: "ItsTimeDismissal") {
                UIApplication.shared.endBackgroundTask(bgTask)
                bgTask = .invalid
            }

            try? await Task.sleep(nanoseconds: 30_000_000_000)

            if self.isShowingItsTime {
                self.isShowingItsTime = false
                if #available(iOS 16.2, *) {
                    await activity.end(nil, dismissalPolicy: .immediate)
                } else {
                    await activity.end(using: nil, dismissalPolicy: .immediate)
                }
                if self.prayerActivity?.id == activity.id {
                    self.prayerActivity = nil
                }
            }

            if bgTask != .invalid {
                UIApplication.shared.endBackgroundTask(bgTask)
                bgTask = .invalid
            }
        }
    }

    func endLiveActivity() {
        isShowingItsTime = false
        guard let activity = prayerActivity else { return }
        Task {
            if #available(iOS 16.2, *) {
                await activity.end(nil, dismissalPolicy: .immediate)
            } else {
                await activity.end(using: nil, dismissalPolicy: .immediate)
            }
        }
        prayerActivity = nil
    }

    func cleanupExpiredActivities() {
        Task {
            if #available(iOS 16.2, *) {
                for activity in Activity<PrayerAttributes>.activities {
                    if activity.content.state.targetDate < Date() && !activity.content.state.isTime {
                        await activity.end(nil, dismissalPolicy: .immediate)
                    }
                }
            }
        }
    }

    func tryStartLiveActivityOnForeground() {
        cleanupExpiredActivities()
        guard prayerActivity == nil, !isShowingItsTime else { return }
        guard let prayer = nextPrayer else { return }
        let remaining = prayer.time.timeIntervalSinceNow
        guard remaining > 0 && remaining <= 3600 else { return }
        startLiveActivity(for: prayer, mosque: displayMosqueName)
    }
#endif
}
