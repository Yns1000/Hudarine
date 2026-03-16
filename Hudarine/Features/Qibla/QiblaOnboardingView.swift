import SwiftUI

struct QiblaOnboardingView: View {
    private let steps: [OnboardingStep] = [
        OnboardingStep(
            icon: "Kaaba-02",
            title: "Qibla Direction",
            body: "The Qibla is the direction of the Kaaba in Mecca. All Muslims face this direction during prayer, no matter where they are in the world.",
            isAssetIcon: true
        ),
        OnboardingStep(
            icon: "compass.drawing",
            title: "Smart Compass",
            body: "The compass uses your GPS and phone sensors to precisely calculate the angle between your location and the Kaaba in real time."
        ),
        OnboardingStep(
            icon: "hand.raised.circle.fill",
            title: "Perfect Alignment",
            body: "When you're aligned with the Qibla, the compass lights up and your phone gently vibrates. Hold it flat for the best accuracy."
        )
    ]

    var body: some View {
        FeatureOnboardingView(
            steps: steps,
            tintColors: [Theme.Colors.accentWarm, Theme.Colors.secondary]
        )
    }
}
