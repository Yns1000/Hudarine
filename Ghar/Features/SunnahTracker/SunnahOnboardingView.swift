import SwiftUI

struct SunnahOnboardingView: View {
    private let steps: [OnboardingStep] = [
        OnboardingStep(
            icon: "ruku",
            title: "Track Your Sunnahs",
            body: "Build consistency with prophetic habits. Every Sunnah you practice brings reward and brings you closer to spiritual excellence.",
            isAssetIcon: true
        ),
        OnboardingStep(
            icon: "books.vertical.circle.fill",
            title: "Curated Library",
            body: "Choose from a selection of authentic Sunnahs organized by category: Morning, Prayer, Dhikr, Behaviour, Night, and Weekly."
        ),
        OnboardingStep(
            icon: "chart.line.uptrend.xyaxis.circle.fill",
            title: "Track Your Progress",
            body: "See your weekly consistency at a glance. The tracker shows how many Sunnahs you've completed each day to keep you motivated."
        ),
        OnboardingStep(
            icon: "plus.circle.fill",
            title: "Make It Yours",
            body: "Create custom habits with personalized reminders. Set the frequency, time, and goal that works best for your routine."
        )
    ]

    var body: some View {
        FeatureOnboardingView(
            steps: steps,
            tintColors: [Theme.Colors.primary, Theme.Colors.primaryLight]
        )
    }
}
