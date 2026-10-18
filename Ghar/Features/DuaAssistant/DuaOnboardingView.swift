import SwiftUI

struct DuaOnboardingView: View {
    private let steps: [OnboardingStep] = [
        OnboardingStep(
            icon: "dua",
            title: "Authentic Duas",
            body: "A curated library of invocations organized by category, with Arabic text, transliteration, translation and authentic sources.",
            isAssetIcon: true
        ),
        OnboardingStep(
            icon: "sun.and.horizon.fill",
            title: "Morning & Evening Adhkar",
            body: "Complete your daily adhkar with guided counters. Tap each dhikr to count its repetitions and build a streak day after day."
        ),
        OnboardingStep(
            icon: "heart.fill",
            title: "Favorites & Sharing",
            body: "Save the duas you recite most with the heart button, and share them with your loved ones in one tap."
        ),
        OnboardingStep(
            icon: "bell.badge.fill",
            title: "Adhkar Reminders",
            body: "Enable reminders after Fajr and Asr so you never miss your morning and evening remembrance of Allah."
        )
    ]

    var body: some View {
        FeatureOnboardingView(
            steps: steps,
            tintColors: [Theme.Colors.primary, Theme.Colors.primaryLight]
        )
    }
}
