import SwiftUI

struct HijriCalendarOnboardingView: View {
    private let steps: [OnboardingStep] = [
        OnboardingStep(
            icon: "calendar",
            title: String(localized: "Islamic Dates", bundle: LanguageManager.bundle),
            body: String(localized: "Track Hijri dates effortlessly alongside Gregorian dates, helping you stay connected to the Islamic year.", bundle: LanguageManager.bundle),
            isAssetIcon: false
        ),
        OnboardingStep(
            icon: "moon.stars.fill",
            title: String(localized: "Sunnah Fasting", bundle: LanguageManager.bundle),
            body: String(localized: "Easily spot the White Days (13th, 14th, 15th) and Sunnah Mondays & Thursdays to plan your optional fasts.", bundle: LanguageManager.bundle),
            isAssetIcon: false
        ),
        OnboardingStep(
            icon: "star.circle.fill",
            title: String(localized: "Islamic Events", bundle: LanguageManager.bundle),
            body: String(localized: "Stay updated on important dates like Ramadan, Eid, Laylat al-Qadr, and the Day of Arafah.", bundle: LanguageManager.bundle),
            isAssetIcon: false
        )
    ]

    var body: some View {
        FeatureOnboardingView(
            steps: steps,
            tintColors: [Theme.Colors.primary, Theme.Colors.primaryLight]
        )
    }
}
