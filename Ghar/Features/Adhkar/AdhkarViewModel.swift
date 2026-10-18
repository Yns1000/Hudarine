import Foundation
import SwiftUI

enum AdhkarTiming: String {
    case morning
    case evening

    var localizedTitle: String {
        switch self {
        case .morning: return String(localized: "Morning Adhkar", bundle: LanguageManager.bundle)
        case .evening: return String(localized: "Evening Adhkar", bundle: LanguageManager.bundle)
        }
    }
}

@Observable
final class AdhkarViewModel {
    let timing: AdhkarTiming
    var items: [UmmahDua] = []
    var isLoading = true
    var loadFailed = false
    var counts: [String: Int] = [:]
    private var loadedDay = AdhkarViewModel.dayKey(for: Date())

    private let defaults = UserDefaults.standard
    private static let streakKey = "adhkar_streak"
    private static let lastCompletedDayKey = "adhkar_lastCompletedDay"

    init(timing: AdhkarTiming) {
        self.timing = timing
        loadCounts()
    }

    func load() async {
        refreshCountsForNewDayIfNeeded()
        isLoading = true
        loadFailed = false
        do {
            items = try await UmmahAPIService.shared.duas(category: timing.rawValue)
            isLoading = false
        } catch {
            isLoading = false
            loadFailed = true
        }
    }

    func refreshCountsForNewDayIfNeeded() {
        let today = Self.dayKey(for: Date())
        guard today != loadedDay else { return }
        loadedDay = today
        counts = [:]
        loadCounts()
    }

    private var countsKey: String {
        "adhkar_counts_\(timing.rawValue)_\(Self.dayKey(for: Date()))"
    }

    private static func dayKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd"
        return formatter.string(from: date)
    }

    func targetCount(for item: UmmahDua) -> Int {
        max(1, item.repeatCount ?? 1)
    }

    func count(for item: UmmahDua) -> Int {
        counts[String(item.id)] ?? 0
    }

    func isDone(_ item: UmmahDua) -> Bool {
        count(for: item) >= targetCount(for: item)
    }

    var completedCount: Int {
        items.filter { isDone($0) }.count
    }

    var progress: Double {
        guard !items.isEmpty else { return 0 }
        return Double(completedCount) / Double(items.count)
    }

    var isSessionComplete: Bool {
        !items.isEmpty && completedCount == items.count
    }

    func increment(_ item: UmmahDua) {
        guard !isDone(item) else { return }
        counts[String(item.id)] = count(for: item) + 1
        saveCounts()

        if isDone(item) {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } else {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }

        if isSessionComplete {
            registerSessionCompletion()
        }
    }

    func reset(_ item: UmmahDua) {
        counts[String(item.id)] = 0
        saveCounts()
    }

    private func loadCounts() {
        guard let stored = defaults.dictionary(forKey: countsKey) as? [String: Int] else { return }
        counts = stored
    }

    private func saveCounts() {
        defaults.set(counts, forKey: countsKey)
    }

    var streak: Int {
        let lastDay = defaults.string(forKey: Self.lastCompletedDayKey) ?? ""
        let today = Self.dayKey(for: Date())
        let yesterday = Self.dayKey(for: Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())

        guard lastDay == today || lastDay == yesterday else { return 0 }
        return defaults.integer(forKey: Self.streakKey)
    }

    private func registerSessionCompletion() {
        let today = Self.dayKey(for: Date())
        let lastDay = defaults.string(forKey: Self.lastCompletedDayKey) ?? ""
        guard lastDay != today else { return }

        let yesterday = Self.dayKey(for: Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())
        let currentStreak = lastDay == yesterday ? defaults.integer(forKey: Self.streakKey) : 0

        defaults.set(currentStreak + 1, forKey: Self.streakKey)
        defaults.set(today, forKey: Self.lastCompletedDayKey)
    }
}
