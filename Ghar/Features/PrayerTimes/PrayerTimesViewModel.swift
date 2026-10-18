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
        didSet {
            AppGroup.shared.set(currentMosqueIndex, forKey: AppConstants.Keys.currentMosqueIndex)
            if oldValue != currentMosqueIndex {
                UserDefaults.standard.set(0, forKey: "pushToStartRegisteredAt")
                registerPushToStartSchedule()
            }
        }
    }

    var prayersCache: [String: [PrayerEntry]] = [:]
    var mosqueNamesCache: [String: String] = [:]
    var mosqueAddressesCache: [String: String] = [:]

    var searchResults: [MosqueSearchResult] = []
    var isSearching = false
    var searchError: String?
    var hasSearched = false

    let proximityService = MosqueProximityService.shared
    var travelInfo: TravelInfo?
    var suggestedMosqueIndex: Int?
    private var suggestionDismissedThisSession = false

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
#if canImport(ActivityKit)
        observeRemoteActivities()
        if #available(iOS 17.2, *) {
            observePushToStartToken()
        }
#endif
    }

    private func setupLifecycleObservers() {
        NotificationCenter.default.addObserver(
            forName: UIApplication.willEnterForegroundNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.startCountdown()
        }

#if canImport(ActivityKit)
        NotificationCenter.default.addObserver(
            forName: UIApplication.didEnterBackgroundNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                await self?.detachLiveActivityForBackground()
            }
        }
#endif

#if canImport(ActivityKit)
        NotificationCenter.default.addObserver(
            forName: .prayerActivityDismissed,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.prayerActivity = nil
            self?.isShowingItsTime = false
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

            if trimmed == "-" || trimmed == "–" || trimmed == "," {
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

    var isEidPeriod: Bool {
        let hijri = Calendar(identifier: .islamicUmmAlQura)
        let components = hijri.dateComponents([.month, .day], from: HijriDateHelper.adjusted())
        guard let month = components.month, let day = components.day else { return false }

        let nearFitr = (month == 9 && day >= 27) || (month == 10 && day <= 1)
        let nearAdha = month == 12 && day >= 7 && day <= 10
        return nearFitr || nearAdha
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

        let hasStoredData = applyStoredCalendar(forSlug: slug)

        isLoading = !hasStoredData
        errorMessage = nil
        if !hasStoredData {
            mosqueName = mosque.name
        } else {
            startCountdown()
        }

        Task { @MainActor in
            do {
                let confData = try await service.fetchPrayerTimes(slug: slug)
                parsePrayerData(confData, forSlug: slug)
                isLoading = false
                startCountdown()
                checkMosqueProximity()
            } catch {
                isLoading = false
                if !hasStoredData {
                    errorMessage = error.localizedDescription
                }
            }
        }
    }

    func addMosque(name: String, slug: String, localisation: String? = nil, latitude: Double? = nil, longitude: Double? = nil) {
        if let existingIndex = savedMosques.firstIndex(where: { $0.slug == slug }) {
            switchToMosque(at: existingIndex)
            return
        }

        guard savedMosques.count < 5 else { return }

        let mosque = SavedMosque(name: name, slug: slug, localisation: localisation, latitude: latitude, longitude: longitude)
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
        PrayerCalendarStore.shared.delete(slug: slug)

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

    private func awaitLocation(timeout: TimeInterval) async -> CLLocation? {
        locationManager.requestPermission()
        locationManager.startUpdating()
        defer { locationManager.stopUpdating() }

        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if let location = locationManager.location {
                return location
            }
            try? await Task.sleep(for: .milliseconds(200))
        }
        return locationManager.location
    }

    func searchNearby() {
        isSearching = true
        searchError = nil
        searchResults = []

        Task { @MainActor in
            guard let location = await awaitLocation(timeout: 8) else {
                searchError = String(localized: "Could not determine your location", bundle: LanguageManager.bundle)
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

    func checkMosqueProximity() {
        guard let mosque = currentMosque else { return }
        proximityService.resetDismissalIfNewDay()

        Task { @MainActor in
            guard let location = await awaitLocation(timeout: 5) else { return }
            proximityService.checkProximity(to: mosque)
            updateNearestMosqueSuggestion(from: location)
            await updateTravelInfo(from: location)
        }
    }

    private func updateNearestMosqueSuggestion(from location: CLLocation) {
        guard !suggestionDismissedThisSession, savedMosques.count > 1 else {
            suggestedMosqueIndex = nil
            return
        }

        let distances: [(index: Int, distance: Double)] = savedMosques.enumerated().compactMap { index, mosque in
            guard let latitude = mosque.latitude, let longitude = mosque.longitude else { return nil }
            let distance = location.distance(from: CLLocation(latitude: latitude, longitude: longitude))
            return (index, distance)
        }

        guard let current = distances.first(where: { $0.index == currentMosqueIndex }),
              let nearest = distances.min(by: { $0.distance < $1.distance }),
              nearest.index != currentMosqueIndex,
              current.distance - nearest.distance > 5_000,
              nearest.distance < current.distance / 2 else {
            suggestedMosqueIndex = nil
            return
        }

        suggestedMosqueIndex = nearest.index
    }

    func dismissMosqueSuggestion() {
        suggestionDismissedThisSession = true
        suggestedMosqueIndex = nil
    }

    func acceptMosqueSuggestion() {
        guard let index = suggestedMosqueIndex else { return }
        suggestedMosqueIndex = nil
        switchToMosque(at: index)
    }

    private func updateTravelInfo(from location: CLLocation) async {
        guard let mosque = currentMosque,
              !isShowingTomorrowSchedule,
              let next = nextPrayer,
              next.name.isSalat else {
            travelInfo = nil
            return
        }

        let arrival = next.time
        guard arrival > Date() else {
            travelInfo = nil
            return
        }

        let info = await TravelTimeService.shared.travelInfo(
            to: mosque,
            from: location,
            arrivalBy: arrival,
            prayerName: next.name.localizedName
        )
        travelInfo = info

        if let info {
            notificationManager.scheduleLeaveReminder(for: info, mosqueName: displayMosqueName)
        } else {
            notificationManager.cancelLeaveReminder()
        }
    }

    func recalculateLocalPrayers() {
        if let location = locationManager.location {
            applyLocalPrayers(coordinate: location.coordinate)
            return
        }

        Task { @MainActor in
            guard let location = await awaitLocation(timeout: 5) else { return }
            applyLocalPrayers(coordinate: location.coordinate)
        }
    }

    private func applyLocalPrayers(coordinate: CLLocationCoordinate2D) {
        let rawMethod = UserDefaults.standard.string(forKey: "calculationMethod") ?? CalculationMethod.uoif.rawValue
        let method = CalculationMethod(rawValue: rawMethod) ?? .uoif
        let calc = LocalPrayerCalculator(method: method, coordinate: coordinate, date: Date())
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
                        await refreshNotificationSchedule()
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
        Task { @MainActor in
            await refreshNotificationSchedule()
        }
    }

    func toggleNotification(for prayerName: PrayerName) {
        let current = notificationStates[prayerName.rawValue] ?? true
        let newValue = !current
        notificationStates[prayerName.rawValue] = newValue
        notificationManager.setNotificationEnabled(newValue, for: prayerName)
        Task { @MainActor in
            await refreshNotificationSchedule()
        }
    }

    func refreshNotificationSchedule() async {
        await HadithNotificationManager.shared.reschedule()
        await notificationManager.rescheduleAllPrayerNotifications(
            fallbackPrayers: prayers,
            fallbackMosqueName: displayMosqueName
        )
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
            errorMessage = String(localized: "No prayer time data available", bundle: LanguageManager.bundle)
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

        if times.count >= 6 {
            entries = buildSixSlotEntries(times: times, iqamaTimes: confData.iqamaTimes)
        } else if times.count >= 5 {
            let iqamaMapping: [PrayerName: Int] = [.fajr: 0, .dhuhr: 1, .asr: 2, .maghrib: 3, .isha: 4]
            let fivePrayers: [PrayerName] = [.fajr, .dhuhr, .asr, .maghrib, .isha]

            for (index, name) in fivePrayers.enumerated() {
                if let date = parseTimeString(times[index]) {
                    let iqama = resolveIqamaTime(for: name, prayerDate: date, iqamaTimes: confData.iqamaTimes, mapping: iqamaMapping)
                    entries.append(PrayerEntry(name: name, time: date, isNext: false, isPassed: date <= now, iqamaTime: iqama))

                    if name == .fajr, let shuruqStr = confData.shuruq, let shuruqDate = parseTimeString(shuruqStr) {
                        entries.append(PrayerEntry(name: .sunrise, time: shuruqDate, isNext: false, isPassed: shuruqDate <= now))
                    }
                }
            }
        }

        insertImsakAndJumua(
            into: &entries,
            imsakNbMinBeforeFajr: confData.imsakNbMinBeforeFajr,
            jumuaTimeString: confData.jumuaTime
        )

        prayers = entries
        prayersCache[slug] = entries
        mosqueNamesCache[slug] = mosqueName
        mosqueAddressesCache[slug] = mosqueAddress

        updateMosqueCoordinatesIfNeeded(slug: slug, latitude: confData.latitude, longitude: confData.longitude)
        persistYearCalendar(confData, forSlug: slug)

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

    private func buildSixSlotEntries(times: [String], iqamaTimes: [String]?) -> [PrayerEntry] {
        let iqamaMapping: [PrayerName: Int] = [.fajr: 0, .dhuhr: 1, .asr: 2, .maghrib: 3, .isha: 4]
        let mapping: [(Int, PrayerName)] = [
            (0, .fajr), (1, .sunrise), (2, .dhuhr),
            (3, .asr), (4, .maghrib), (5, .isha)
        ]
        let now = Date()

        var entries: [PrayerEntry] = []
        for (index, name) in mapping {
            guard index < times.count, let date = parseTimeString(times[index]) else { continue }
            let iqama = resolveIqamaTime(for: name, prayerDate: date, iqamaTimes: iqamaTimes, mapping: iqamaMapping)
            entries.append(PrayerEntry(name: name, time: date, isNext: false, isPassed: date <= now, iqamaTime: iqama))
        }
        return entries
    }

    private func insertImsakAndJumua(into entries: inout [PrayerEntry], imsakNbMinBeforeFajr: Int, jumuaTimeString: String?) {
        let now = Date()

        if imsakNbMinBeforeFajr > 0, let fajr = entries.first(where: { $0.name == .fajr })?.time {
            let imsakDate = fajr.addingTimeInterval(-Double(imsakNbMinBeforeFajr) * 60)
            entries.insert(
                PrayerEntry(name: .imsak, time: imsakDate, isNext: false, isPassed: imsakDate <= now),
                at: 0
            )
        }

        if isFriday, let jumuaStr = jumuaTimeString, let jumuaDate = parseTimeString(jumuaStr) {
            let entry = PrayerEntry(name: .jumua, time: jumuaDate, isNext: false, isPassed: jumuaDate <= now)
            if let dhuhrIdx = entries.firstIndex(where: { $0.name == .dhuhr }) {
                entries.insert(entry, at: entries.index(after: dhuhrIdx))
            } else {
                entries.append(entry)
            }
        }
    }

    private func applyStoredCalendar(forSlug slug: String) -> Bool {
        let store = PrayerCalendarStore.shared
        guard let stored = store.load(slug: slug),
              let todayTimes = store.times(on: Date(), slug: slug),
              todayTimes.count >= 6 else { return false }

        var entries = buildSixSlotEntries(
            times: todayTimes,
            iqamaTimes: store.iqamaTimes(on: Date(), slug: slug)
        )
        insertImsakAndJumua(
            into: &entries,
            imsakNbMinBeforeFajr: stored.imsakNbMinBeforeFajr,
            jumuaTimeString: stored.jumuaTime
        )
        guard !entries.isEmpty else { return false }

        mosqueName = stored.mosqueName
        mosqueAddress = stored.localisation ?? ""
        jumuaTime = stored.jumuaTime
        jumuaTime2 = stored.jumuaTime2
        prayers = entries
        prayersCache[slug] = entries
        mosqueNamesCache[slug] = stored.mosqueName
        mosqueAddressesCache[slug] = stored.localisation ?? ""

        if let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date()),
           let tomorrowTimes = store.times(on: tomorrow, slug: slug) {
            tomorrowTimesCache[slug] = tomorrowTimes
        }

        persistPrayersCacheForWidget()
        loadNotificationStates()
        recalculateNextPrayer()
        schedulePrayerNotificationsIfNeeded()
        return true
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

    private func persistYearCalendar(_ confData: MawaqitConfData, forSlug slug: String) {
        guard let yearCalendar = confData.yearCalendar else { return }
        let stored = StoredPrayerCalendar(
            slug: slug,
            mosqueName: mosqueName,
            localisation: confData.localisation,
            timezone: confData.timezone,
            imsakNbMinBeforeFajr: confData.imsakNbMinBeforeFajr,
            jumuaTime: confData.jumuaTime,
            jumuaTime2: confData.jumuaTime2,
            fetchedAt: Date(),
            calendar: yearCalendar,
            iqamaCalendar: confData.yearIqamaCalendar,
            facilities: confData.facilities
        )
        PrayerCalendarStore.shared.save(stored)
    }

    private func updateMosqueCoordinatesIfNeeded(slug: String, latitude: Double?, longitude: Double?) {
        guard let lat = latitude, let lon = longitude,
              let index = savedMosques.firstIndex(where: { $0.slug == slug }),
              savedMosques[index].latitude == nil else { return }

        let old = savedMosques[index]
        savedMosques[index] = SavedMosque(
            id: old.id,
            name: old.name,
            slug: old.slug,
            localisation: old.localisation,
            addedDate: old.addedDate,
            latitude: lat,
            longitude: lon
        )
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
    private func makeActivityState(for prayer: PrayerEntry, isTime: Bool) -> PrayerAttributes.ContentState {
        PrayerAttributes.ContentState(
            prayerName: prayer.name.localizedName,
            prayerIcon: prayer.name.icon,
            targetDate: prayer.time,
            isTime: isTime,
            headerLabel: String(localized: "Next prayer", bundle: LanguageManager.bundle),
            countdownLabel: String(localized: "In", bundle: LanguageManager.bundle),
            nowLabel: String(localized: "Now", bundle: LanguageManager.bundle),
            itsTimeLabel: String(localized: "It's time", bundle: LanguageManager.bundle),
            iqamaDate: prayer.iqamaTime,
            iqamaLabel: String(localized: "Iqama", bundle: LanguageManager.bundle)
        )
    }

    var pendingActivityCleanupDate: Date? {
        Activity<PrayerAttributes>.activities
            .filter { $0.activityState == .active }
            .map { activity in
                let state = activity.content.state
                return (state.iqamaDate ?? state.targetDate.addingTimeInterval(10 * 60)).addingTimeInterval(10 * 60)
            }
            .filter { $0 > Date() }
            .min()
    }

    func detachLiveActivityForBackground() async {
        guard let activity = prayerActivity, activity.activityState == .active else { return }
        let state = activity.content.state
        guard state.targetDate <= Date() else { return }

        let dismissalDate = (state.iqamaDate ?? state.targetDate).addingTimeInterval(10 * 60)
        await activity.end(
            ActivityContent(state: state, staleDate: state.targetDate),
            dismissalPolicy: .after(max(dismissalDate, Date().addingTimeInterval(60)))
        )
        prayerActivity = nil
        isShowingItsTime = false
    }

    func startLiveActivity(for prayer: PrayerEntry, mosque: String) {
        let timeRemaining = prayer.time.timeIntervalSinceNow
        guard timeRemaining > 0 && timeRemaining <= 3600 else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        guard !PrayerActivityDismissal.isDismissed(targetDate: prayer.time) else { return }

        if let existing = Activity<PrayerAttributes>.activities.first(where: { $0.activityState == .active }) {
            if abs(existing.content.state.targetDate.timeIntervalSince(prayer.time)) < 60 {
                prayerActivity = existing
                updateLiveActivity(for: prayer)
                return
            }
            Task {
                await existing.end(nil, dismissalPolicy: .immediate)
            }
        }

        let attributes = PrayerAttributes(mosqueName: mosque)
        let state = makeActivityState(for: prayer, isTime: false)

        prayerActivity = try? Activity.request(
            attributes: attributes,
            content: ActivityContent(state: state, staleDate: prayer.time),
            pushType: .token
        )

        if let created = prayerActivity {
            Task { [weak self] in
                try? await Task.sleep(nanoseconds: 2_000_000_000)
                guard self?.prayerActivity?.id == created.id else { return }
                for other in Activity<PrayerAttributes>.activities
                where other.id != created.id {
                    await other.end(nil, dismissalPolicy: .immediate)
                }
            }
        }

        if let activity = prayerActivity {
            let cleanupDate = (prayer.iqamaTime ?? prayer.time.addingTimeInterval(10 * 60)).addingTimeInterval(10 * 60)
            Task {
                for await tokenData in activity.pushTokenUpdates {
                    let token = tokenData.map { String(format: "%02x", $0) }.joined()
                    await Self.registerPushCleanup(token: token, endAt: cleanupDate)
                }
            }
        }
    }

    func observeRemoteActivities() {
        guard #available(iOS 17.2, *) else { return }
        Task {
            for await activity in Activity<PrayerAttributes>.activityUpdates {
                let state = activity.content.state
                let cleanup = (state.iqamaDate ?? state.targetDate.addingTimeInterval(600)).addingTimeInterval(600)

                if let slug = currentMosque?.slug,
                   let dayPrayers = PrayerCalendarStore.shared.prayerDates(on: state.targetDate, slug: slug),
                   !dayPrayers.contains(where: { abs($0.time.timeIntervalSince(state.targetDate)) < 120 }) {
                    await activity.end(nil, dismissalPolicy: .immediate)
                    continue
                }

                registerPushToStartSchedule()

                for other in Activity<PrayerAttributes>.activities
                where other.id != activity.id
                    && other.activityState == .active
                    && abs(other.content.state.targetDate.timeIntervalSince(state.targetDate)) < 60 {
                    await other.end(nil, dismissalPolicy: .immediate)
                }

                Task {
                    for await tokenData in activity.pushTokenUpdates {
                        let token = tokenData.map { String(format: "%02x", $0) }.joined()
                        await Self.registerPushCleanup(token: token, endAt: cleanup)
                    }
                }
            }
        }
    }

    func registerPushToStartSchedule() {
        guard #available(iOS 17.2, *) else { return }
        guard let mosque = currentMosque else { return }
        Task {
            await Self.refreshPushToStartSchedule(mosque: mosque)
        }
    }

    func observePushToStartToken() {
        guard #available(iOS 17.2, *) else { return }
        Task { [weak self] in
            for await tokenData in Activity<PrayerAttributes>.pushToStartTokenUpdates {
                guard let mosque = self?.currentMosque else { continue }
                let token = tokenData.map { String(format: "%02x", $0) }.joined()
                await Self.sendStartScheduleIfNeeded(token: token, mosque: mosque)
            }
        }
    }

    static func refreshPushToStartSchedule(mosque: SavedMosque) async {
        guard #available(iOS 17.2, *) else { return }
        guard let tokenData = Activity<PrayerAttributes>.pushToStartToken else { return }
        let token = tokenData.map { String(format: "%02x", $0) }.joined()
        await sendStartScheduleIfNeeded(token: token, mosque: mosque)
    }

    private static func sendStartScheduleIfNeeded(token: String, mosque: SavedMosque) async {
        let last = UserDefaults.standard.double(forKey: "pushToStartRegisteredAt")
        let lastToken = UserDefaults.standard.string(forKey: "pushToStartLastToken")
        let withinThrottle = Date().timeIntervalSince1970 - last <= 6 * 3600
        guard token != lastToken || !withinThrottle else { return }
        await sendStartSchedule(token: token, mosque: mosque)
    }

    private static func sendStartSchedule(token: String, mosque: SavedMosque) async {
        var entries: [[String: Any]] = []
        let calendar = Calendar.current
        let now = Date()

        for dayOffset in 0..<3 {
            guard let day = calendar.date(byAdding: .day, value: dayOffset, to: now),
                  let dayPrayers = PrayerCalendarStore.shared.prayerDates(on: day, slug: mosque.slug) else { continue }
            let dayIqamas = PrayerCalendarStore.shared.iqamaTimes(on: day, slug: mosque.slug)
            for prayer in dayPrayers {
                guard let name = PrayerName(rawValue: prayer.name), name.isSalat else { continue }
                let sendAt = prayer.time.addingTimeInterval(-45 * 60)
                guard sendAt > now else { continue }
                let iqama = Self.scheduledIqamaDate(for: name, prayerTime: prayer.time, day: day, iqamaTimes: dayIqamas)
                var state: [String: Any] = [
                    "prayerName": name.localizedName,
                    "prayerIcon": name.icon,
                    "targetDate": prayer.time.timeIntervalSince1970,
                    "isTime": false,
                    "headerLabel": String(localized: "Next prayer", bundle: LanguageManager.bundle),
                    "countdownLabel": String(localized: "In", bundle: LanguageManager.bundle),
                    "nowLabel": String(localized: "Now", bundle: LanguageManager.bundle),
                    "itsTimeLabel": String(localized: "It's time", bundle: LanguageManager.bundle),
                    "iqamaLabel": String(localized: "Iqama", bundle: LanguageManager.bundle)
                ]
                if let iqama {
                    state["iqamaDate"] = iqama.timeIntervalSince1970
                }
                entries.append([
                    "sendAt": sendAt.timeIntervalSince1970,
                    "staleDate": prayer.time.timeIntervalSince1970,
                    "endAt": (iqama ?? prayer.time.addingTimeInterval(10 * 60)).addingTimeInterval(10 * 60).timeIntervalSince1970,
                    "attributes": ["mosqueName": MosqueTranslationService.nameIsArabic(mosque.name)
                        ? MosqueTranslationService.translateArabicName(mosque.name)
                        : mosque.name],
                    "state": state
                ])
            }
        }

        guard !entries.isEmpty else { return }
        var payload: [String: Any] = ["token": token, "entries": entries]
        if let previous = UserDefaults.standard.string(forKey: "pushToStartLastToken"), previous != token {
            payload["oldToken"] = previous
        }
        if await Self.postToPushServer(path: "schedule", payload: payload) {
            UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "pushToStartRegisteredAt")
            UserDefaults.standard.set(token, forKey: "pushToStartLastToken")
        }
    }

    private static func scheduledIqamaDate(for name: PrayerName, prayerTime: Date, day: Date, iqamaTimes: [String]?) -> Date? {
        let mapping: [PrayerName: Int] = [.fajr: 0, .dhuhr: 1, .asr: 2, .maghrib: 3, .isha: 4]
        guard let iqamas = iqamaTimes, let idx = mapping[name], idx < iqamas.count else { return nil }
        let raw = iqamas[idx]
        if raw.hasPrefix("+"), let minutes = Int(raw.dropFirst()) {
            return minutes > 0 ? prayerTime.addingTimeInterval(Double(minutes) * 60) : nil
        }
        let parts = raw.split(separator: ":").compactMap { Int($0) }
        guard parts.count >= 2 else { return nil }
        let calendar = Calendar.current
        return calendar.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: calendar.startOfDay(for: day))
    }

    private static func registerPushCleanup(token: String, endAt: Date) async {
        _ = await postToPushServer(path: "register", payload: [
            "token": token,
            "endAt": endAt.timeIntervalSince1970
        ])
    }

    private static func postToPushServer(path: String, payload: [String: Any]) async -> Bool {
        guard let url = URL(string: "https://push.alghar.app/\(path)"),
              let body = try? JSONSerialization.data(withJSONObject: payload) else { return false }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(AppSecrets.pushKey, forHTTPHeaderField: "x-ghar-key")
        request.timeoutInterval = 10
        request.httpBody = body
        for delay in [0.0, 2.0, 8.0] {
            if delay > 0 {
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            }
            if let (_, response) = try? await URLSession.shared.data(for: request),
               let code = (response as? HTTPURLResponse)?.statusCode {
                if code == 200 { return true }
                if code < 500 { return false }
            }
        }
        return false
    }

    func updateLiveActivity(for prayer: PrayerEntry) {
        guard let activity = prayerActivity else { return }
        let state = makeActivityState(for: prayer, isTime: false)
        Task {
            await activity.update(ActivityContent(state: state, staleDate: prayer.time))
        }
    }

    func showItsTimeLiveActivity(for prayer: PrayerEntry) {
        guard let activity = prayerActivity, !isShowingItsTime else { return }

        isShowingItsTime = true
        let state = makeActivityState(for: prayer, isTime: true)

        Task {
            let title = String(
                format: String(localized: "Time for %@", bundle: LanguageManager.bundle),
                prayer.name.localizedName
            )
            let body = String(
                format: String(localized: "It is time for %@ prayer at %@.", bundle: LanguageManager.bundle),
                prayer.name.localizedName, displayMosqueName
            )
            let alertConfig = AlertConfiguration(
                title: LocalizedStringResource(stringLiteral: title),
                body: LocalizedStringResource(stringLiteral: body),
                sound: .default
            )
            await activity.update(
                ActivityContent(state: state, staleDate: nil, relevanceScore: 100),
                alertConfiguration: alertConfig
            )

            try? await Task.sleep(nanoseconds: 30_000_000_000)

            if self.isShowingItsTime {
                self.isShowingItsTime = false
                await activity.end(nil, dismissalPolicy: .immediate)
                if self.prayerActivity?.id == activity.id {
                    self.prayerActivity = nil
                }
            }
        }
    }

    func endLiveActivity() {
        isShowingItsTime = false
        guard let activity = prayerActivity else { return }
        Task {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        prayerActivity = nil
    }

    func cleanupExpiredActivities() {
        Task {
            for activity in Activity<PrayerAttributes>.activities {
                let expiredSince = Date().timeIntervalSince(activity.content.state.targetDate)
                if expiredSince > 120 {
                    await activity.end(nil, dismissalPolicy: .immediate)
                }
            }
        }
    }

    func tryStartLiveActivityOnForeground() {
        registerPushToStartSchedule()
        cleanupExpiredActivities()
        PrayerActivityDismissal.clear()
        if let existing = prayerActivity, existing.activityState != .active {
            prayerActivity = nil
        }
        guard prayerActivity == nil, !isShowingItsTime else { return }
        guard let prayer = nextPrayer else { return }
        let remaining = prayer.time.timeIntervalSinceNow
        guard remaining > 0 && remaining <= 3600 else { return }
        startLiveActivity(for: prayer, mosque: displayMosqueName)
    }
#endif
}
