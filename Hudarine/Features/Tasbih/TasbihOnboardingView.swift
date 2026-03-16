import SwiftUI

struct TasbihOnboardingView: View {
    private let steps: [OnboardingStep] = [
        OnboardingStep(
            icon: "circle.dotted.circle",
            title: "Dhikr Counter",
            body: "A beautiful digital tasbih to help you remember Allah. Tap the button to count your dhikr and track your progress toward your goal."
        ),
        OnboardingStep(
            icon: "text.book.closed",
            title: "8 Built-in Dhikr",
            body: "Switch between SubhanAllah, Alhamdulillah, Allahu Akbar and 5 more essential adhkar. Swipe left or right to browse them all."
        ),
        OnboardingStep(
            icon: "target",
            title: "Flexible Targets",
            body: "Choose a target of 33, 99, 100, 500 or 1000. The progress ring fills up as you count and celebrates when you reach your goal."
        ),
        OnboardingStep(
            icon: "chart.bar.fill",
            title: "Track Your Journey",
            body: "Your total dhikr count and completed sessions are saved automatically. Build a consistent habit and watch your numbers grow."
        )
    ]

    var body: some View {
        FeatureOnboardingView(
            steps: steps,
            tintColors: [Theme.Colors.primary, Theme.Colors.primaryLight]
        )
    }
}
