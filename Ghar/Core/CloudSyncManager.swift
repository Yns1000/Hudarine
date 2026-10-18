import Foundation
import Combine

final class CloudSyncManager: ObservableObject {
    static let shared = CloudSyncManager()

    private let cloudStore = NSUbiquitousKeyValueStore.default
    private let localStore = UserDefaults.standard
    private let groupStore = AppGroup.shared
    private var isSyncing = false

    private let ignoredPrefixes = [
        "Apple", "NS", "WebKit", "com.apple", "INNext",
        "AK", "PK", "CK", "MK"
    ]

    private let syncableKeys: Set<String> = [
        "hasCompletedOnboarding",
        "selectedAppTheme",
        "isDarkModeForced",
        "hasSeenFastingOnboarding",
        "hasSeenTasbihOnboarding",
        "hasSeenSunnahOnboarding",
        "hasSeenQadaOnboarding",
        "hasSeenQuranOnboarding",
        "hasSeenDashboardOnboarding",
        "hasSeenQiblaOnboarding",
        "hasSeenZakatOnboarding",
        "hasSeenSadaqahOnboarding",
        "lastFinanceTab",
        "nisabStandardRaw",
        "calculationMethod",
        "useLocalCalculation",
        "lastCalendarMode",
        "appLanguage",
        AppConstants.Keys.pushNotificationsEnabled,
        AppConstants.Keys.fastingRemindersEnabled,
        AppConstants.Keys.isDarkModeForced,
        AppConstants.Keys.savedMosquesData,
        AppConstants.Keys.currentMosqueIndex,
        AppConstants.Keys.currentMosqueName,
        AppConstants.Keys.selectedMosqueSlug,
        AppConstants.Keys.selectedMosqueName,
        AppConstants.Keys.dashboardFeatureOrder,
        AppConstants.Keys.Quran.lastReadSurah,
        AppConstants.Keys.Quran.lastReadSurahName,
        AppConstants.Keys.Quran.lastReadAyah,
        AppConstants.Keys.Quran.favorites,
        AppConstants.Keys.Quran.reciter,
        AppConstants.Keys.Quran.translation,
        AppConstants.Keys.Quran.fontSize,
        AppConstants.Keys.Quran.showTranslation,
        AppConstants.Keys.Quran.enableTajweed,
    ]

    private init() {}

    func start() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(localDidChange),
            name: UserDefaults.didChangeNotification,
            object: nil
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(cloudDidChange(_:)),
            name: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: cloudStore
        )

        cloudStore.synchronize()
        pullFromCloud()
    }

    @objc private func localDidChange() {
        guard !isSyncing else { return }
        pushToCloud()
    }

    @objc private func cloudDidChange(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let reason = userInfo[NSUbiquitousKeyValueStoreChangeReasonKey] as? Int else {
            pullFromCloud()
            return
        }

        if reason == NSUbiquitousKeyValueStoreServerChange ||
           reason == NSUbiquitousKeyValueStoreInitialSyncChange {
            pullFromCloud()
        }
    }

    private func pushToCloud() {
        for key in syncableKeys {
            if let value = groupStore.object(forKey: key) {
                setCloudValue(value, forKey: key)
            } else if let value = localStore.object(forKey: key) {
                setCloudValue(value, forKey: key)
            }
        }
        cloudStore.synchronize()
    }

    private func pullFromCloud() {
        isSyncing = true
        defer { isSyncing = false }

        let cloudDict = cloudStore.dictionaryRepresentation

        for (key, value) in cloudDict {
            guard syncableKeys.contains(key) else { continue }

            if isAppGroupKey(key) {
                setLocalValue(value, forKey: key, in: groupStore)
            } else {
                setLocalValue(value, forKey: key, in: localStore)
            }
        }
    }

    private func isAppGroupKey(_ key: String) -> Bool {
        let appGroupKeys: Set<String> = [
            AppConstants.Keys.savedMosquesData,
            AppConstants.Keys.currentMosqueIndex,
            AppConstants.Keys.prayersCacheWidget,
            AppConstants.Keys.currentMosqueName,
            AppConstants.Keys.pushNotificationsEnabled,
            AppConstants.Keys.fastingRemindersEnabled,
            AppConstants.Keys.isDarkModeForced,
            AppConstants.Keys.hasCompletedOnboarding,
            AppConstants.Keys.selectedMosqueSlug,
            AppConstants.Keys.selectedMosqueName,
            AppConstants.Keys.dashboardFeatureOrder,
            AppConstants.Keys.Quran.lastReadSurah,
            AppConstants.Keys.Quran.lastReadSurahName,
            AppConstants.Keys.Quran.lastReadAyah,
            AppConstants.Keys.Quran.favorites,
            AppConstants.Keys.Quran.reciter,
            AppConstants.Keys.Quran.translation,
            AppConstants.Keys.Quran.fontSize,
            AppConstants.Keys.Quran.showTranslation,
            AppConstants.Keys.Quran.enableTajweed,
        ]
        return appGroupKeys.contains(key)
    }

    private func setCloudValue(_ value: Any, forKey key: String) {
        switch value {
        case let v as String: cloudStore.set(v, forKey: key)
        case let v as Int: cloudStore.set(v, forKey: key)
        case let v as Double: cloudStore.set(v, forKey: key)
        case let v as Bool: cloudStore.set(v, forKey: key)
        case let v as Data: cloudStore.set(v, forKey: key)
        case let v as [String]: cloudStore.set(v, forKey: key)
        default: break
        }
    }

    private func setLocalValue(_ value: Any, forKey key: String, in store: UserDefaults) {
        switch value {
        case let v as String: store.set(v, forKey: key)
        case let v as Int: store.set(v, forKey: key)
        case let v as Double: store.set(v, forKey: key)
        case let v as Bool: store.set(v, forKey: key)
        case let v as Data: store.set(v, forKey: key)
        case let v as [String]: store.set(v, forKey: key)
        default: break
        }
    }
}
