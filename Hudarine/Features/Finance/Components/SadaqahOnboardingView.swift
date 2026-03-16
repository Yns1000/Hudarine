import SwiftUI

struct SadaqahOnboardingView: View {
    private let steps: [OnboardingStep] = [
        OnboardingStep(
            icon: "charity",
            title: "What is Sadaqah?",
            body: "Sadaqah is voluntary charity in Islam. Unlike Zakat, it's not obligatory but highly encouraged. Every act of kindness, no matter how small, is a Sadaqah.",
            isAssetIcon: true
        ),
        OnboardingStep(
            icon: "heart.circle.fill",
            title: "Many Forms of Giving",
            body: "Sadaqah isn't limited to money, a smile, helping someone, sharing a meal, or even removing an obstacle from the road are all forms of Sadaqah."
        ),
        OnboardingStep(
            icon: "shield.checkered",
            title: "Verified Charities",
            body: "We only feature thoroughly verified organizations to ensure your donations reach those who need them most, with full transparency."
        ),
        OnboardingStep(
            icon: "arrow.up.heart.fill",
            title: "Start Giving",
            body: "Browse active campaigns and pick the cause that speaks to your heart. Every contribution matters, no matter the size."
        )
    ]

    var body: some View {
        FeatureOnboardingView(
            steps: steps,
            tintColors: [Theme.Colors.primary, Theme.Colors.primaryLight]
        )
    }
}
