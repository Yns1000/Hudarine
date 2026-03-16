import SwiftUI

struct PrayerTimesOnboardingView: View {
    private let steps: [OnboardingStep] = [
        OnboardingStep(
            icon: "salah-time",
            title: "Live Prayer Times",
            body: "Get accurate prayer and iqama times straight from your mosque's screen. Made possible thanks to the incredible work of Mawaqit, may Allah reward them.",
            isAssetIcon: true
        ),
        OnboardingStep(
            icon: "bell.circle.fill",
            title: "Never Miss a Prayer",
            body: "Enable notifications for each prayer. You'll be alerted at the exact adhan time of your mosque so you're always on time."
        ),
        OnboardingStep(
            icon: "mosque-location",
            title: "Multiple Mosques",
            body: "Add several mosques and swipe between them. Perfect when you travel or attend different locations for Jumu'ah and daily prayers.",
            isAssetIcon: true
        ),
        OnboardingStep(
            icon: "timer",
            title: "Live Countdown",
            body: "See exactly how much time remains before the next prayer. The countdown updates in real time on your dashboard and in the prayer screen."
        ),
        OnboardingStep(
            icon: "function",
            title: "Local Calculation",
            body: "No mosque nearby? Choose from 6 trusted calculation methods (MWL, ISNA, UOIF…) to get accurate prayer times based on your GPS location. Switch between mosque and local mode anytime."
        ),
        OnboardingStep(
            icon: "apps.iphone",
            title: "Widget & Lock Screen",
            body: "Add a home screen widget to see prayer times at a glance. You can also add a lock screen widget so you never even need to unlock your phone. Long-press your home or lock screen, tap +, and search for Hudarine."
        )
    ]

    var body: some View {
        FeatureOnboardingView(
            steps: steps,
            tintColors: [Theme.Colors.primary, Theme.Colors.primaryLight]
        )
    }
}
