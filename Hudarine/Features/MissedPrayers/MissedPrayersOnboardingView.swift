import SwiftUI

struct MissedPrayersOnboardingView: View {
    private let steps: [OnboardingStep] = [
        OnboardingStep(
            icon: "clock.arrow.circlepath",
            title: "Make Up Missed Prayers",
            body: "Qada is the obligation to make up prayers you've missed. This tool helps you track your progress and stay motivated on your journey."
        ),
        OnboardingStep(
            icon: "calendar.badge.plus",
            title: "Set Your Goal",
            body: "Enter the number of days you need to make up. Each day adds 5 prayers : Fajr, Dhuhr, Asr, Maghrib and Isha. You can always add more later."
        ),
        OnboardingStep(
            icon: "checkmark.circle.fill",
            title: "Track Each Prayer",
            body: "Tap the checkmark next to any prayer when you complete a make-up. Use the \"Complete Full Day\" button when you pray all 5 at once."
        ),
        OnboardingStep(
            icon: "chart.line.uptrend.xyaxis.circle.fill",
            title: "Watch Your Progress",
            body: "The circular gauge fills up as you progress. Every prayer counts, stay consistent and you'll get there, in sha Allah."
        )
    ]

    var body: some View {
        FeatureOnboardingView(
            steps: steps,
            tintColors: [Theme.Colors.accentWarm, Theme.Colors.secondary]
        )
    }
}
