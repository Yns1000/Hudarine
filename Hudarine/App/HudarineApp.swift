import SwiftUI
import SwiftData
import UserNotifications

class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .badge])
    }
}

@main
struct HudarineApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @Environment(\.scenePhase) var scenePhase

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            SunnahHabit.self,
            FinanceEntry.self,
            BookmarkedAyah.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            let urls = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
            if let appSupport = urls.first {
                let storeURL = appSupport.appendingPathComponent("default.store")
                try? FileManager.default.removeItem(at: storeURL)
                try? FileManager.default.removeItem(at: storeURL.appendingPathExtension("shm"))
                try? FileManager.default.removeItem(at: storeURL.appendingPathExtension("wal"))
            }

            do {
                return try ModelContainer(for: schema, configurations: [modelConfiguration])
            } catch {
                fatalError("Could not create ModelContainer after reset: \(error)")
            }
        }
    }()

    @State private var isSplashPresented = true
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("selectedAppTheme") private var selectedTheme: String = AppTheme.emerald.rawValue
    @AppStorage("isDarkModeForced") private var isDarkModeForced = false
    @State private var prayerViewModel = PrayerTimesViewModel()

    var body: some Scene {
        WindowGroup {
            ZStack {
                if hasCompletedOnboarding {
                    MainTabView()
                        .modelContainer(sharedModelContainer)
                } else {
                    OnboardingView()
                }

                if isSplashPresented {
                    SplashScreenView(isPresented: $isSplashPresented)
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            .tint(AppTheme.current.color)
            .preferredColorScheme(isDarkModeForced ? .dark : nil)
            .environment(prayerViewModel)
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    #if canImport(ActivityKit)
                    prayerViewModel.tryStartLiveActivityOnForeground()
                    #endif
                }
            }
        }
    }
}
