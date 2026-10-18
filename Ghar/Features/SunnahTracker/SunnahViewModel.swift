import Foundation
import SwiftData
import SwiftUI

@Observable
final class SunnahViewModel {
    private var modelContext: ModelContext
    private let notificationManager = NotificationManager.shared

    var habits: [SunnahHabit] = []
    var catalog: [SunnahHabitSeed] = []

    let sectionOrder = ["Morning", "Prayer", "Dhikr", "Behaviour", "Night", "Weekly"]

    static func localizedCategory(_ key: String) -> String {
        String(localized: String.LocalizationValue(key), bundle: LanguageManager.bundle)
    }

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadCatalog()
        fetchHabits()
    }

    func fetchHabits() {
        let descriptor = FetchDescriptor<SunnahHabit>(sortBy: [SortDescriptor(\.sortOrder)])
        habits = (try? modelContext.fetch(descriptor)) ?? []
    }

    private func loadCatalog() {
        guard let url = Bundle.main.url(forResource: "default_sunnahs", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let seeds = try? JSONDecoder().decode([SunnahHabitSeed].self, from: data)
        else { return }
        catalog = seeds
    }

    var availableCatalogItems: [SunnahHabitSeed] {
        let existingTitles = Set(habits.map(\.titleEn))
        return catalog.filter { !existingTitles.contains($0.titleEn) }
    }

    var groupedCatalog: [(key: String, items: [SunnahHabitSeed])] {
        let available = availableCatalogItems
        let dict = Dictionary(grouping: available, by: \.category)
        return sectionOrder.compactMap { key in
            guard let items = dict[key], !items.isEmpty else { return nil }
            return (key: key, items: items)
        }
    }

    func addFromCatalog(_ seed: SunnahHabitSeed) {
        let maxOrder = habits.map(\.sortOrder).max() ?? -1
        let habit = SunnahHabit(
            titleFr: seed.titleFr,
            titleEn: seed.titleEn,
            titleAr: seed.titleAr ?? "",
            iconName: seed.iconName,
            category: seed.category,
            frequency: seed.parsedFrequency,
            targetPerDay: seed.targetPerDay,
            sortOrder: maxOrder + 1,
            weekDay: seed.weekDay ?? 2
        )
        modelContext.insert(habit)
        try? modelContext.save()
        fetchHabits()
    }

    func addMultipleFromCatalog(_ seeds: [SunnahHabitSeed]) {
        var order = (habits.map(\.sortOrder).max() ?? -1)
        for seed in seeds {
            order += 1
            let habit = SunnahHabit(
                titleFr: seed.titleFr,
                titleEn: seed.titleEn,
                titleAr: seed.titleAr ?? "",
                iconName: seed.iconName,
                category: seed.category,
                frequency: seed.parsedFrequency,
                targetPerDay: seed.targetPerDay,
                sortOrder: order,
                weekDay: seed.weekDay ?? 2
            )
            modelContext.insert(habit)
        }
        try? modelContext.save()
        fetchHabits()
    }

    func addCustomHabit(
        titleEn: String,
        iconName: String,
        category: String,
        frequency: SunnahFrequency,
        targetPerDay: Int,
        weekDay: Int,
        reminderEnabled: Bool,
        reminderHour: Int,
        reminderMinute: Int,
        scheduledTimes: [ScheduledTimeSlot]
    ) {
        let maxOrder = habits.map(\.sortOrder).max() ?? -1
        let habit = SunnahHabit(
            titleEn: titleEn,
            iconName: iconName,
            category: category.isEmpty ? "Dhikr" : category,
            frequency: frequency,
            targetPerDay: max(1, targetPerDay),
            sortOrder: maxOrder + 1,
            isCustom: true,
            reminderEnabled: reminderEnabled,
            reminderHour: reminderHour,
            reminderMinute: reminderMinute,
            weekDay: weekDay,
            scheduledTimes: scheduledTimes
        )
        modelContext.insert(habit)
        try? modelContext.save()
        if reminderEnabled { notificationManager.scheduleReminder(for: habit) }
        fetchHabits()
    }

    func saveEditedHabit(_ habit: SunnahHabit) {
        try? modelContext.save()
        notificationManager.updateReminder(for: habit)
        fetchHabits()
    }

    func deleteHabit(_ habit: SunnahHabit) {
        notificationManager.cancelReminder(for: habit)
        modelContext.delete(habit)
        try? modelContext.save()
        fetchHabits()
    }

    func toggleHabit(_ habit: SunnahHabit) {
        habit.toggleCompletion(for: Date())
        try? modelContext.save()
        fetchHabits()
    }

    func isCompletedToday(_ habit: SunnahHabit) -> Bool {
        habit.isCompleted(on: Date())
    }

    func completionsToday(_ habit: SunnahHabit) -> Int {
        habit.completionsCount(on: Date())
    }

    func updateReminder(for habit: SunnahHabit) {
        try? modelContext.save()
        notificationManager.updateReminder(for: habit)
    }

    func requestNotificationPermission() async -> Bool {
        do {
            return try await notificationManager.requestAuthorization()
        } catch {
            return false
        }
    }

    var notificationsAuthorized: Bool {
        notificationManager.isAuthorized
    }

    var groupedHabits: [(key: String, habits: [SunnahHabit])] {
        let dict = Dictionary(grouping: habits, by: \.category)
        return sectionOrder.compactMap { key in
            guard let items = dict[key], !items.isEmpty else { return nil }
            return (key: key, habits: items)
        }
    }

    var completedCount: Int {
        habits.filter { $0.isCompleted(on: Date()) }.count
    }

    var totalCount: Int {
        habits.count
    }

    var dailyProgress: Double {
        guard totalCount > 0 else { return 0 }
        return Double(completedCount) / Double(totalCount)
    }

    var motivationalMessage: String {
        if habits.isEmpty { return String(localized: "Add your first sunnah to begin", bundle: LanguageManager.bundle) }
        switch dailyProgress {
        case 0: return String(localized: "Start your day with intention", bundle: LanguageManager.bundle)
        case 0.01..<0.5: return String(localized: "Great start, keep going!", bundle: LanguageManager.bundle)
        case 0.5..<1.0: return String(localized: "You're doing amazing!", bundle: LanguageManager.bundle)
        default: return String(localized: "Ma sha Allah, all done!", bundle: LanguageManager.bundle)
        }
    }

    var weekDays: [(date: Date, letter: String, hasActivity: Bool)] {
        let calendar = Calendar(identifier: .gregorian)
        let today = calendar.startOfDay(for: Date())
        guard let weekInterval = calendar.dateInterval(of: .weekOfYear, for: today) else { return [] }
        let formatter = DateFormatter()
        // Lettres de jour dans la langue de l'app (L M M J V S D en français, etc.)
        formatter.locale = Locale(identifier: LanguageManager.current.resolvedCode)
        formatter.setLocalizedDateFormatFromTemplate("EEEEE")

        return (0..<7).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: weekInterval.start) else { return nil }
            let letter = formatter.string(from: day)
            let active = habits.contains { $0.isCompleted(on: day) }
            return (date: day, letter: letter, hasActivity: active)
        }
    }

    func isToday(_ date: Date) -> Bool {
        Calendar.current.isDateInToday(date)
    }
}
