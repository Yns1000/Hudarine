import Foundation

public struct AppConstants {
    public static let appGroupSuiteName = "group.ghar.app"
    
    public struct Keys {
        public static let savedMosquesData = "savedMosquesData"
        public static let currentMosqueIndex = "currentMosqueIndex"
        public static let prayersCacheWidget = "prayersCacheWidget"
        public static let currentMosqueName = "currentMosqueName"
        public static let pushNotificationsEnabled = "pushNotificationsEnabled"
        public static let prayerWarningsEnabled = "prayerWarningsEnabled"
        public static let jumuaReminderEnabled = "jumuaReminderEnabled"
        public static let fastingRemindersEnabled = "fastingRemindersEnabled"
        public static let isDarkModeForced = "isDarkModeForced"
        public static let hasCompletedOnboarding = "hasCompletedOnboarding"
        public static let selectedMosqueSlug = "selectedMosqueSlug"
        public static let selectedMosqueName = "selectedMosqueName"
        public static let dashboardFeatureOrder = "dashboardFeatureOrder_v2"
        
        public struct Quran {
            public static let lastReadSurah = "quran_lastReadSurah"
            public static let lastReadSurahName = "quran_lastReadSurahName"
            public static let lastReadAyah = "quran_lastReadAyah"
            public static let favorites = "quran_favorites"
            public static let reciter = "quran_reciter"
            public static let translation = "quran_translation"
            public static let fontSize = "quran_fontSize"
            public static let showTranslation = "quran_showTranslation"
            public static let enableTajweed = "quran_enableTajweed"
        }
    }
}
