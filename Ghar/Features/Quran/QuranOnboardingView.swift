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
        ),
        OnboardingStep(
            icon: "square.and.arrow.up.circle.fill",
            title: "Share Beautiful Verses",
            body: "Tap the share button on any verse to create an elegant image card, perfect for sending to loved ones."
        ),
        OnboardingStep(
            icon: "moon.zzz.fill",
            title: "Sleep Timer",
            body: "Fall asleep to the recitation: set a 15, 30 or 60 minute timer from the player. It finishes the current verse, then stops gently."
        )
    ]

    var body: some View {
        FeatureOnboardingView(
            steps: steps,
            tintColors: [Theme.Colors.primary, Theme.Colors.primaryLight]
        )
    }
}
