import Foundation
import BackgroundTasks
import WidgetKit
#if canImport(ActivityKit)
import ActivityKit
#endif

final class BackgroundRefreshManager {
    static let shared = BackgroundRefreshManager()
    static let taskIdentifier = "app.ghar.refresh"
    static let activityCleanupIdentifier = "app.ghar.activityCleanup"

    private init() {}

    func scheduleNextRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: Self.taskIdentifier)
        request.earliestBeginDate = Date().addingTimeInterval(24 * 3600)
        try? BGTaskScheduler.shared.submit(request)
    }

    func scheduleActivityCleanup(at date: Date) {
        guard date > Date() else { return }
        let request = BGAppRefreshTaskRequest(identifier: Self.activityCleanupIdentifier)
        request.earliestBeginDate = date
        try? BGTaskScheduler.shared.submit(request)
    }

    func performActivityCleanup() async {
        await Self.endExpiredLiveActivities()
        WidgetCenter.shared.reloadAllTimelines()
    }

    func performRefresh() async {
        if let mosque = currentMosque() {
            let slug = mosque.slug
            if let confData = try? await MawaqitService.shared.fetchPrayerTimes(slug: slug),
               let yearCalendar = confData.yearCalendar {
                let stored = StoredPrayerCalendar(
                    slug: slug,
                    mosqueName: confData.name ?? "",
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

            await HadithNotificationManager.shared.reschedule()
            await NotificationManager.shared.rescheduleAllPrayerNotifications()
            await PrayerTimesViewModel.refreshPushToStartSchedule(mosque: mosque)
        }

        if UserDefaults.standard.bool(forKey: "adhkarRemindersEnabled") {
            NotificationManager.shared.scheduleAdhkarReminders()
        }

        await Self.endExpiredLiveActivities()
        WidgetCenter.shared.reloadAllTimelines()
        scheduleNextRefresh()
    }

    private func currentMosque() -> SavedMosque? {
        guard let data = AppGroup.shared.data(forKey: AppConstants.Keys.savedMosquesData),
              let mosques = try? JSONDecoder().decode([SavedMosque].self, from: data),
              !mosques.isEmpty else { return nil }
        let index = AppGroup.shared.integer(forKey: AppConstants.Keys.currentMosqueIndex)
        guard index >= 0, index < mosques.count else { return mosques.first }
        return mosques[index]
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
}
