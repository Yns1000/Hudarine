import SwiftUI

struct QuranOnboardingView: View {
    private let steps: [OnboardingStep] = [
        OnboardingStep(
            icon: "quran-01",
            title: "The Holy Quran",
            body: "Read the Quran with a clean, beautiful interface. All 114 Surahs are available with translation and Tajweed rules highlighted.",
            isAssetIcon: true
        ),
        OnboardingStep(
            icon: "bookmark.circle.fill",
            title: "Continue Reading",
            body: "Your last reading position is saved automatically. Pick up exactly where you left off with a single tap."
        ),
        OnboardingStep(
            icon: "flag.checkered.circle.fill",
            title: "Khatam Goal",
            body: "Set a goal to complete the entire Quran. Choose your pace and track your daily progress toward finishing the recitation."
        ),
        OnboardingStep(
            icon: "star.circle.fill",
            title: "Favorites",
            body: "Bookmark your favorite Surahs for quick access. Filter by Meccan, Medinan, or your personal favorites."
        )
    ]

    var body: some View {
        FeatureOnboardingView(
            steps: steps,
            tintColors: [Theme.Colors.primary, Theme.Colors.primaryLight]
        )
    }
}
