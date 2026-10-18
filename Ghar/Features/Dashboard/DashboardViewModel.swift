import SwiftUI

@Observable
final class DashboardViewModel {

    struct Feature: Identifiable {
        let id = UUID()
        let title: String
        let subtitle: String
        let icon: String
        var isSystemIcon: Bool = true
        let color: Color
        let destination: Destination
        var isComingSoon: Bool = false
    }

    enum Destination: String, Hashable, Codable {
        case prayerTimes
        case qibla
        case duaAssistant
        case sunnahTracker
        case quran
        case finance
        case missedPrayers
        case fastingTracker
        case hijriCalendar
        case asmaAlHusna
        case tasbih
        case hadithLibrary
        case prophetStories
        case guides
    }

    enum BentoCard: String, CaseIterable, Codable {
        case khatam
        case quranReading
        case asmaAlHusna
        case fasting
        case sunnah

        var title: String {
            switch self {
            case .khatam: return String(localized: "Khatam", bundle: LanguageManager.bundle)
            case .quranReading: return String(localized: "Reading", bundle: LanguageManager.bundle)
            case .asmaAlHusna: return String(localized: "99 Names", bundle: LanguageManager.bundle)
            case .fasting: return String(localized: "Fasting", bundle: LanguageManager.bundle)
            case .sunnah: return String(localized: "Sunnah", bundle: LanguageManager.bundle)
            }
        }

        var icon: String {
            switch self {
            case .khatam: return "book.fill"
            case .quranReading: return "book.pages.fill"
            case .asmaAlHusna: return "list.star"
            case .fasting: return "moon.stars.fill"
            case .sunnah: return "checkmark.seal.fill"
            }
        }

        var color: Color {
            switch self {
            case .khatam: return Theme.Colors.primary
            case .quranReading: return Theme.Colors.secondary
            case .asmaAlHusna: return Theme.Colors.accentWarm
            case .fasting: return Theme.Colors.secondary
            case .sunnah: return Theme.Colors.primary
            }
        }
    }

    var visibleBentoCards: Set<BentoCard> = Set(BentoCard.allCases) {
        didSet { saveBentoVisibility() }
    }

    func isBentoVisible(_ card: BentoCard) -> Bool {
        visibleBentoCards.contains(card)
    }

    func toggleBento(_ card: BentoCard) {
        if visibleBentoCards.contains(card) {
            visibleBentoCards.remove(card)
        } else {
            visibleBentoCards.insert(card)
        }
    }

    private func saveBentoVisibility() {
        let rawValues = visibleBentoCards.map { $0.rawValue }
        if let data = try? JSONEncoder().encode(rawValues) {
            UserDefaults.standard.set(data, forKey: "dashboard_bento_visibility")
        }
    }

    private func loadBentoVisibility() {
        guard let data = UserDefaults.standard.data(forKey: "dashboard_bento_visibility"),
              let rawValues = try? JSONDecoder().decode([String].self, from: data)
        else { return }
        var cards = Set(rawValues.compactMap { BentoCard(rawValue: $0) })
        if !UserDefaults.standard.bool(forKey: "bento_hasQuranReading") {
            UserDefaults.standard.set(true, forKey: "bento_hasQuranReading")
            cards.insert(.quranReading)
        }
        visibleBentoCards = cards
    }

    var features: [Feature] = DashboardViewModel.buildFeatures() {
        didSet {
            saveOrder()
        }
    }

    static func buildFeatures() -> [Feature] {
        [
            Feature(
                title: String(localized: "Hadiths", bundle: LanguageManager.bundle),
                subtitle: String(localized: "Read & learn", bundle: LanguageManager.bundle),
                icon: "text.book.closed.fill",
                color: Theme.Colors.secondary,
                destination: .hadithLibrary
            ),
            Feature(
                title: String(localized: "Quran", bundle: LanguageManager.bundle),
                subtitle: String(localized: "Read & listen", bundle: LanguageManager.bundle),
                icon: "quran-01",
                isSystemIcon: false,
                color: Theme.Colors.primary,
                destination: .quran
            ),
            Feature(
                title: String(localized: "Duas", bundle: LanguageManager.bundle),
                subtitle: String(localized: "Authentic invocations", bundle: LanguageManager.bundle),
                icon: "dua",
                isSystemIcon: false,
                color: Theme.Colors.primary,
                destination: .duaAssistant
            ),
            Feature(
                title: String(localized: "Finance", bundle: LanguageManager.bundle),
                subtitle: String(localized: "Zakat & sadaqah", bundle: LanguageManager.bundle),
                icon: "charity",
                isSystemIcon: false,
                color: Theme.Colors.primary,
                destination: .finance
            ),
            Feature(
                title: String(localized: "Calendar", bundle: LanguageManager.bundle),
                subtitle: String(localized: "Hijri & events", bundle: LanguageManager.bundle),
                icon: "calendar.badge.checkmark",
                color: Theme.Colors.accentWarm,
                destination: .hijriCalendar
            ),
            Feature(
                title: String(localized: "Prayer Times", bundle: LanguageManager.bundle),
                subtitle: String(localized: "Schedules & reminders", bundle: LanguageManager.bundle),
                icon: "salah",
                isSystemIcon: false,
                color: Theme.Colors.primary,
                destination: .prayerTimes
            ),
            Feature(
                title: String(localized: "Qibla", bundle: LanguageManager.bundle),
                subtitle: String(localized: "Find direction", bundle: LanguageManager.bundle),
                icon: "Kaaba-02",
                isSystemIcon: false,
                color: Theme.Colors.primary,
                destination: .qibla
            ),
            Feature(
                title: String(localized: "Sunnah Tracker", bundle: LanguageManager.bundle),
                subtitle: String(localized: "Daily habits", bundle: LanguageManager.bundle),
                icon: "checkmark.seal.fill",
                color: Theme.Colors.primary,
                destination: .sunnahTracker
            ),
            Feature(
                title: String(localized: "Missed Prayers", bundle: LanguageManager.bundle),
                subtitle: String(localized: "Qada tracker", bundle: LanguageManager.bundle),
                icon: "clock.arrow.circlepath",
                color: Theme.Colors.accentWarm,
                destination: .missedPrayers
            ),
            Feature(
                title: String(localized: "Fasting", bundle: LanguageManager.bundle),
                subtitle: String(localized: "Track & catch up", bundle: LanguageManager.bundle),
                icon: "moon.stars.circle.fill",
                color: Theme.Colors.secondary,
                destination: .fastingTracker
            ),
            Feature(
                title: String(localized: "99 Names", bundle: LanguageManager.bundle),
                subtitle: String(localized: "Asma Al-Husna", bundle: LanguageManager.bundle),
                icon: "list.star",
                color: Theme.Colors.accentWarm,
                destination: .asmaAlHusna
            ),
            Feature(
                title: String(localized: "Tasbih", bundle: LanguageManager.bundle),
                subtitle: String(localized: "Dhikr counter", bundle: LanguageManager.bundle),
                icon: "circle.dotted.circle",
                color: Theme.Colors.primary,
                destination: .tasbih
            ),
            Feature(
                title: String(localized: "Guides", bundle: LanguageManager.bundle),
                subtitle: String(localized: "Wudu, ghusl, salat", bundle: LanguageManager.bundle),
                icon: "checklist",
                color: Theme.Colors.secondary,
                destination: .guides
            ),
            Feature(
                title: String(localized: "Prophet Stories", bundle: LanguageManager.bundle),
                subtitle: String(localized: "The 25 prophets of the Quran", bundle: LanguageManager.bundle),
                icon: "books.vertical.fill",
                color: Theme.Colors.secondary,
                destination: .prophetStories
            )
        ]
    }

    init() {
        let allFeatures = Self.buildFeatures()
        if let savedOrderData = UserDefaults.standard.data(forKey: AppConstants.Keys.dashboardFeatureOrder),
           let savedOrder = try? JSONDecoder().decode([Destination].self, from: savedOrderData) {

            let sortedFeatures = savedOrder.compactMap { dest in
                allFeatures.first(where: { $0.destination == dest })
            }

            let remainingFeatures = allFeatures.filter { !savedOrder.contains($0.destination) }
            features = sortedFeatures + remainingFeatures

            if !UserDefaults.standard.bool(forKey: "dashboard_financeBumped"),
               let index = features.firstIndex(where: { $0.destination == .finance }),
               index > 3 {
                let finance = features.remove(at: index)
                features.insert(finance, at: 3)
            }
            UserDefaults.standard.set(true, forKey: "dashboard_financeBumped")
        } else {
            features = allFeatures
        }
        loadBentoVisibility()
    }

    func moveFeature(fromOffsets source: IndexSet, toOffset destination: Int) {
        features.move(fromOffsets: source, toOffset: destination)
        saveOrder()
    }
    
    private func saveOrder() {
        let order = features.map { $0.destination }
        if let data = try? JSONEncoder().encode(order) {
            UserDefaults.standard.set(data, forKey: AppConstants.Keys.dashboardFeatureOrder)
        }
    }

    var isFriday: Bool {
        Calendar.current.component(.weekday, from: Date()) == 6
    }

    var showFridayCard: Bool {
        let weekday = Calendar.current.component(.weekday, from: Date())
        let hour = Calendar.current.component(.hour, from: Date())
        return weekday == 6 || (weekday == 5 && hour >= 18)
    }

    var daysUntilRamadan: Int? {
        let hijri = Calendar(identifier: .islamicUmmAlQura)
        let components = hijri.dateComponents([.month, .day], from: HijriDateHelper.adjusted())
        guard components.month == 8, let day = components.day, day >= 16 else { return nil }

        let calendar = Calendar.current
        for offset in 1...30 {
            if let future = calendar.date(byAdding: .day, value: offset, to: Date()),
               hijri.component(.month, from: HijriDateHelper.adjusted(future)) == 9 {
                return offset
            }
        }
        return nil
    }

    var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:
            return String(localized: "Good Morning", bundle: LanguageManager.bundle)
        case 12..<17:
            return String(localized: "Good Afternoon", bundle: LanguageManager.bundle)
        case 17..<21:
            return String(localized: "Good Evening", bundle: LanguageManager.bundle)
        default:
            return String(localized: "Good Night", bundle: LanguageManager.bundle)
        }
    }
}
