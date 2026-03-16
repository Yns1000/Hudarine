import SwiftUI
import UIKit

@Observable
final class TasbihViewModel {
    var count: Int = 0
    var targetIndex: Int {
        get {
            UserDefaults.standard.integer(forKey: "tasbih_target_index")
        }
        set {
            UserDefaults.standard.set(newValue, forKey: "tasbih_target_index")
        }
    }

    var selectedDhikrIndex: Int {
        get {
            UserDefaults.standard.integer(forKey: "tasbih_dhikr_index")
        }
        set {
            UserDefaults.standard.set(newValue, forKey: "tasbih_dhikr_index")
        }
    }

    let targets = [33, 99, 100, 500, 1000]

    let dhikrList: [(arabic: String, transliteration: String, meaning: String)] = [
        ("سُبْحَانَ ٱللَّٰهِ", "SubhanAllah", "Glory be to Allah"),
        ("ٱلْحَمْدُ لِلَّٰهِ", "Alhamdulillah", "Praise be to Allah"),
        ("ٱللَّٰهُ أَكْبَرُ", "Allahu Akbar", "Allah is the Greatest"),
        ("لَا إِلَٰهَ إِلَّا ٱللَّٰهُ", "La ilaha illAllah", "There is no god but Allah"),
        ("أَسْتَغْفِرُ ٱللَّٰهَ", "Astaghfirullah", "I seek forgiveness from Allah"),
        ("لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِٱللَّٰهِ", "La hawla wa la quwwata illa billah", "There is no power except with Allah"),
        ("سُبْحَانَ ٱللَّٰهِ وَبِحَمْدِهِ", "SubhanAllahi wa bihamdihi", "Glory and praise be to Allah"),
        ("صَلَّى ٱللَّٰهُ عَلَيْهِ وَسَلَّمَ", "Sallallahu alayhi wa sallam", "Peace be upon the Prophet ﷺ"),
    ]

    var currentTarget: Int { targets[targetIndex] }
    var currentDhikr: (arabic: String, transliteration: String, meaning: String) { dhikrList[selectedDhikrIndex] }
    var progress: Double { min(Double(count) / Double(currentTarget), 1.0) }
    var isComplete: Bool { count >= currentTarget }
    var totalSessions: Int {
        get { UserDefaults.standard.integer(forKey: "tasbih_total_sessions") }
        set { UserDefaults.standard.set(newValue, forKey: "tasbih_total_sessions") }
    }
    var totalCount: Int {
        get { UserDefaults.standard.integer(forKey: "tasbih_total_count") }
        set { UserDefaults.standard.set(newValue, forKey: "tasbih_total_count") }
    }

    func tap() {
        guard !isComplete else { return }
        count += 1
        totalCount += 1
        let impact = UIImpactFeedbackGenerator(style: .light)
        impact.impactOccurred()
        if isComplete {
            totalSessions += 1
            let notification = UINotificationFeedbackGenerator()
            notification.notificationOccurred(.success)
        }
    }

    func reset() {
        count = 0
        let impact = UIImpactFeedbackGenerator(style: .medium)
        impact.impactOccurred()
    }

    func nextDhikr() {
        selectedDhikrIndex = (selectedDhikrIndex + 1) % dhikrList.count
        count = 0
    }

    func previousDhikr() {
        selectedDhikrIndex = (selectedDhikrIndex - 1 + dhikrList.count) % dhikrList.count
        count = 0
    }
}
