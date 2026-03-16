import SwiftUI

struct ZakatOnboardingView: View {
    private let steps: [OnboardingStep] = [
        OnboardingStep(
            icon: "star.circle.fill",
            title: "What is Zakat?",
            body: "Zakat is the third pillar of Islam. It's an obligatory annual purification of your wealth, meant to cleanse and grow what Allah has blessed you with."
        ),
        OnboardingStep(
            icon: "scalemass.fill",
            title: "The Nisab Threshold",
            body: "Nisab is the minimum wealth you must own before Zakat becomes due. It's based on the value of 85g of gold or 595g of silver at current market prices."
        ),
        OnboardingStep(
            icon: "percent",
            title: "How It's Calculated",
            body: "If your net wealth (assets minus debts) exceeds the Nisab, you owe 2.5% of that total. The calculator uses live gold and silver prices for accuracy."
        ),
        OnboardingStep(
            icon: "list.clipboard.fill",
            title: "How to Use",
            body: "Enter your assets (savings, gold, silver, crypto, stocks) and debts. The calculator instantly shows your yearly Zakat amount with a monthly breakdown for easier planning."
        )
    ]

    var body: some View {
        FeatureOnboardingView(
            steps: steps,
            tintColors: [Theme.Colors.accentWarm, Theme.Colors.secondary]
        )
    }
}
