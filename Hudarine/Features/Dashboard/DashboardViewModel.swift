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
    }

    enum BentoCard: String, CaseIterable, Codable {
        case khatam
        case asmaAlHusna
        case fasting
        case sunnah

        var title: String {
            switch self {
            case .khatam: return "Khatam"
            case .asmaAlHusna: return "99 Names"
            case .fasting: return "Fasting"
            case .sunnah: return "Sunnah"
            }
        }

        var icon: String {
            switch self {
            case .khatam: return "book.fill"
            case .asmaAlHusna: return "list.star"
            case .fasting: return "moon.stars.fill"
            case .sunnah: return "checkmark.seal.fill"
            }
        }

        var color: Color {
            switch self {
            case .khatam: return Theme.Colors.primary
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
        visibleBentoCards = Set(rawValues.compactMap { BentoCard(rawValue: $0) })
    }

    var features: [Feature] = [
        Feature(
            title: "Prayer Times",
            subtitle: "Schedules & reminders",
            icon: "salah",
            isSystemIcon: false,
            color: Theme.Colors.primary,
            destination: .prayerTimes
        ),
        Feature(
            title: "Qibla",
            subtitle: "Find direction",
            icon: "Kaaba-02",
            isSystemIcon: false,
            color: Theme.Colors.primary,
            destination: .qibla
        ),
        Feature(
            title: "Dua Assistant",
            subtitle: "Coming Soon",
            icon: "dua",
            isSystemIcon: false,
            color: Theme.Colors.primary,
            destination: .duaAssistant,
            isComingSoon: true
        ),
        Feature(
            title: "Sunnah Tracker",
            subtitle: "Daily habits",
            icon: "checkmark.seal.fill",
            color: Theme.Colors.primary,
            destination: .sunnahTracker
        ),
        Feature(
            title: "Quran",
            subtitle: "Read & listen",
            icon: "quran-01",
            isSystemIcon: false,
            color: Theme.Colors.primary,
            destination: .quran
        ),
        Feature(
            title: "Finance",
            subtitle: "Zakat & sadaqah",
            icon: "charity",
            isSystemIcon: false,
            color: Theme.Colors.primary,
            destination: .finance
        ),
        Feature(
            title: "Missed Prayers",
            subtitle: "Qada tracker",
            icon: "clock.arrow.circlepath",
            color: Theme.Colors.accentWarm,
            destination: .missedPrayers
        ),
        Feature(
            title: "Fasting",
            subtitle: "Track & catch up",
            icon: "moon.stars.circle.fill",
            color: Theme.Colors.secondary,
            destination: .fastingTracker
        ),
        Feature(
            title: "Calendar",
            subtitle: "Hijri & events",
            icon: "calendar.badge.checkmark",
            color: Theme.Colors.accentWarm,
            destination: .hijriCalendar
        ),
        Feature(
            title: "99 Names",
            subtitle: "Asma Al-Husna",
            icon: "list.star",
            color: Theme.Colors.accentWarm,
            destination: .asmaAlHusna
        ),
        Feature(
            title: "Tasbih",
            subtitle: "Dhikr counter",
            icon: "circle.dotted.circle",
            color: Theme.Colors.primary,
            destination: .tasbih
        )
    ] {
        didSet {
            saveOrder()
        }
    }

    init() {
        if let savedOrderData = UserDefaults.standard.data(forKey: AppConstants.Keys.dashboardFeatureOrder),
           let savedOrder = try? JSONDecoder().decode([Destination].self, from: savedOrderData) {

            let sortedFeatures = savedOrder.compactMap { dest in
                features.first(where: { $0.destination == dest })
            }

            let remainingFeatures = features.filter { !savedOrder.contains($0.destination) }
            features = sortedFeatures + remainingFeatures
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

    var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:
            return "Good Morning"
        case 12..<17:
            return "Good Afternoon"
        case 17..<21:
            return "Good Evening"
        default:
            return "Good Night"
        }
    }
}
