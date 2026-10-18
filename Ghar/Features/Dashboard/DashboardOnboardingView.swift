import SwiftUI

struct DashboardOnboardingView: View {
    private let steps: [OnboardingStep] = [
        OnboardingStep(
            icon: "square.grid.2x2.fill",
            title: "Your Dashboard",
            body: "Your home screen shows everything at a glance, prayer times, stats, quick actions and all your features in one place."
        ),
        OnboardingStep(
            icon: "slider.horizontal.3",
            title: "Fully Modular",
            body: "Show or hide stat cards using the Edit button in the Stats section. Only keep what matters to you, the dashboard adapts to your needs."
        ),
        OnboardingStep(
            icon: "arrow.up.arrow.down",
            title: "Reorder Features",
            body: "Tap Edit in the All Features section to rearrange your feature cards. Drag and drop them in the order you prefer."
        ),
        OnboardingStep(
            icon: "bolt.fill",
            title: "Quick Actions",
            body: "The pill buttons give you instant access to your most-used actions, log a sunnah, open the Quran, or track qada in one tap."
        ),
        OnboardingStep(
            icon: "quote.opening",
            title: "Hadith of the Day",
            body: "Every morning at 8 AM, a short authentic hadith, on your home screen, as a notification and in a widget. Never repeated, drawn from all major collections."
        )
    ]

    var body: some View {
        FeatureOnboardingView(
            steps: steps,
            tintColors: [Theme.Colors.primary, Theme.Colors.primaryLight]
        )
    }
}
