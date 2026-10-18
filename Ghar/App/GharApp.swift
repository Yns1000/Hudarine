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

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        if let collectionId = userInfo["hadithCollection"] as? String,
           let section = userInfo["hadithSection"] as? Int,
           let number = userInfo["hadithNumber"] as? Double {
            HadithNotificationManager.shared.pendingTap = (collectionId, section, number)
            NotificationCenter.default.post(name: .openHadithRequest, object: nil)
        }
        completionHandler()
    }
}

@main
struct GharApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @Environment(\.scenePhase) var scenePhase

    let sharedModelContainer: ModelContainer

    init() {
        let schema = Schema([
            SunnahHabit.self,
            FinanceEntry.self,
            BookmarkedAyah.self,
        ])

        sharedModelContainer = GharApp.makeModelContainer(for: schema)
    }

    private static func makeModelContainer(for schema: Schema) -> ModelContainer {
        let cloudConfig = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .automatic
        )

        if let container = try? ModelContainer(for: schema, configurations: [cloudConfig]) {
            return container
        }

        let urls = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
        if let appSupport = urls.first {
            let storeURL = appSupport.appendingPathComponent("default.store")
            try? FileManager.default.removeItem(at: storeURL)
            try? FileManager.default.removeItem(at: storeURL.appendingPathExtension("shm"))
            try? FileManager.default.removeItem(at: storeURL.appendingPathExtension("wal"))
        }

        if let container = try? ModelContainer(for: schema, configurations: [cloudConfig]) {
            return container
        }

        let localConfig = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        if let container = try? ModelContainer(for: schema, configurations: [localConfig]) {
            return container
        }

        let memoryConfig = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        if let container = try? ModelContainer(for: schema, configurations: [memoryConfig]) {
            return container
        }

        // Dernier recours : conteneur en mémoire à schéma vide. Il ne peut pratiquement
        // pas échouer (aucun modèle à migrer, aucun store disque), ce qui évite un crash
        // au lancement. Le cœur de l'app (prières, qibla, histoires, guides) reste
        // fonctionnel ; seules les 3 fonctions SwiftData (habitudes, finance, marque-pages
        // Coran) sont dégradées, leurs fetch échouant proprement au lieu de faire planter.
        if let fallback = try? ModelContainer(
            for: Schema([]),
            configurations: [ModelConfiguration(schema: Schema([]), isStoredInMemoryOnly: true)]
        ) {
            return fallback
        }

        // Cas véritablement irrécupérable (framework SwiftData défaillant) : crash
        // explicite et diagnostiquable plutôt qu'un `try!` opaque.
        fatalError("SwiftData indisponible : impossible d'initialiser le moindre ModelContainer.")
    }

    @StateObject private var cloudSync = CloudSyncManager.shared
    @State private var isSplashPresented = true
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @AppStorage("selectedAppTheme") private var selectedTheme: String = AppTheme.emerald.rawValue
    @AppStorage("isDarkModeForced") private var isDarkModeForced = false
    @AppStorage("appLanguage") private var appLanguage: String = AppLanguage.system.rawValue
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
            .id(appLanguage)
            .onOpenURL { url in
                guard url.scheme == "ghar" else { return }
                if url.host == "surah", let n = Int(url.pathComponents.dropFirst().first ?? "") {
                    NotificationCenter.default.post(name: .openSurahRequest, object: nil, userInfo: ["number": n])
                }
                if url.host == "qada" {
                    NotificationCenter.default.post(name: .openQadaRequest, object: nil)
                }
                if url.host == "hadith" {
                    let parts = url.pathComponents.filter { $0 != "/" }
                    if parts.count >= 3, let section = Int(parts[1]), let number = Double(parts[2]) {
                        HadithNotificationManager.shared.pendingTap = (parts[0], section, number)
                        NotificationCenter.default.post(name: .openHadithRequest, object: nil)
                    }
                }
            }
            .tint(AppTheme.current.color)
            .preferredColorScheme(isDarkModeForced ? .dark : nil)
            .environment(\.locale, effectiveLocale)
            .environment(\.layoutDirection, effectiveLayoutDirection)
            .environment(prayerViewModel)
            .onAppear {
                cloudSync.start()
            }
            .onChange(of: appLanguage) { _, newValue in
                if let lang = AppLanguage(rawValue: newValue) {
                    LanguageManager.shared.update(to: lang)
                    Task {
                        await prayerViewModel.refreshNotificationSchedule()
                    }
                }
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    #if canImport(ActivityKit)
                    prayerViewModel.tryStartLiveActivityOnForeground()
                    #endif
                } else if newPhase == .background {
                    BackgroundRefreshManager.shared.scheduleNextRefresh()
                    #if canImport(ActivityKit)
                    if let cleanupDate = prayerViewModel.pendingActivityCleanupDate {
                        BackgroundRefreshManager.shared.scheduleActivityCleanup(at: cleanupDate)
                    }
                    #endif
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
                Task {
                    await prayerViewModel.refreshNotificationSchedule()
                }
            }
        }
        .backgroundTask(.appRefresh(Self.refreshTaskIdentifier)) {
            await BackgroundRefreshManager.shared.performRefresh()
        }
        .backgroundTask(.appRefresh(BackgroundRefreshManager.activityCleanupIdentifier)) {
            await BackgroundRefreshManager.shared.performActivityCleanup()
        }
    }

    private static let refreshTaskIdentifier = BackgroundRefreshManager.taskIdentifier

    private var effectiveLocale: Locale {
        guard let lang = AppLanguage(rawValue: appLanguage), lang != .system else {
            return .current
        }
        return lang.locale
    }

    private var effectiveLayoutDirection: LayoutDirection {
        guard let lang = AppLanguage(rawValue: appLanguage), lang != .system else {
            return Locale.current.language.script?.identifier == "Arab" ? .rightToLeft : .leftToRight
        }
        return lang.layoutDirection
    }
}
