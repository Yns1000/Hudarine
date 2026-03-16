import SwiftUI

struct FastingOnboardingView: View {
    private let steps: [OnboardingStep] = [
        OnboardingStep(
            icon: "moon.stars",
            title: "Track Your Fasting",
            body: "Keep track of missed fasting days during Ramadan and catch up before the next one. Every day you make up brings you closer to your goal."
        ),
        OnboardingStep(
            icon: "calendar.badge.clock",
            title: "Smart Ramadan Mode",
            body: "The app automatically detects when Ramadan begins using the Islamic calendar. During Ramadan, quickly log missed days with a single tap."
        ),
        OnboardingStep(
            icon: "bell.badge",
            title: "Monthly Reminders",
            body: "Enable notifications to receive a gentle reminder on the 1st of each month with the number of days you still need to catch up."
        ),
        OnboardingStep(
            icon: "heart.circle.fill",
            title: "Catch Up Before Ramadan",
            body: "Your progress is tracked with a beautiful gauge that fills up as you fast. Stay consistent and be ready for the next Ramadan, in sha Allah."
        )
    ]

    var body: some View {
        FeatureOnboardingView(
            steps: steps,
            tintColors: [Theme.Colors.secondary, Theme.Colors.accentWarm]
        )
    }
}
