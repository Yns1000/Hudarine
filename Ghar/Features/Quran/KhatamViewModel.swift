import Foundation

@Observable
final class KhatamViewModel {
    static let shared = KhatamViewModel()

    var activePlan: KhatamPlan?

    private let defaults = UserDefaults.standard
    private let storageKey = "khatam_activePlan"

    private init() {
        loadPlan()
    }

    var hasActivePlan: Bool {
        activePlan != nil
    }

    func createPlan(durationDays: Int) {
        activePlan = KhatamPlan.create(durationDays: durationDays)
        savePlan()
    }

    func addAyahsRead(_ count: Int) {
        guard var plan = activePlan, count > 0 else { return }
        plan.ayahsRead = min(plan.ayahsRead + count, KhatamPlan.totalAyahs)
        activePlan = plan
        savePlan()
    }

    func recordSurahRead(numberOfAyahs: Int) {
        addAyahsRead(numberOfAyahs)
    }

    func deletePlan() {
        activePlan = nil
        defaults.removeObject(forKey: storageKey)
    }

    func updatePlan(durationDays: Int) {
        guard var plan = activePlan else { return }
        let newEnd = Calendar.current.date(byAdding: .day, value: durationDays, to: Date()) ?? Date()
        plan = KhatamPlan(
            id: plan.id,
            startDate: plan.startDate,
            targetEndDate: newEnd,
            ayahsRead: plan.ayahsRead
        )
        activePlan = plan
        savePlan()
    }

    func resetProgress() {
        guard var plan = activePlan else { return }
        plan.ayahsRead = 0
        activePlan = plan
        savePlan()
    }

    private func savePlan() {
        guard let plan = activePlan,
              let data = try? JSONEncoder().encode(plan) else { return }
        defaults.set(data, forKey: storageKey)
    }

    private func loadPlan() {
        guard let data = defaults.data(forKey: storageKey),
              let plan = try? JSONDecoder().decode(KhatamPlan.self, from: data) else { return }
        activePlan = plan
    }
}
