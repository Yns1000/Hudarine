import SwiftUI

struct OnboardingStep {
    let icon: String
    let isAssetIcon: Bool
    let title: String
    let body: String

    init(icon: String, title: String, body: String, isAssetIcon: Bool = false) {
        self.icon = icon
        self.isAssetIcon = isAssetIcon
        self.title = title
        self.body = body
    }
}

struct FeatureOnboardingView: View {
    let steps: [OnboardingStep]
    var tintColors: [Color] = [Theme.Colors.accentWarm, Theme.Colors.secondary]
    @Environment(\.dismiss) private var dismiss
    @State private var currentStep = 0

    private var isLastStep: Bool { currentStep == steps.count - 1 }

    var body: some View {
        VStack(spacing: 0) {
            grabBar
                .padding(.top, 10)

            Spacer()

            VStack(spacing: Theme.Spacing.xl) {
                iconSection
                    .frame(height: 100)

                textSection
                    .frame(height: 160, alignment: .top)
                    .padding(.horizontal, Theme.Spacing.lg)
            }

            Spacer()

            bottomControls
                .padding(.horizontal, Theme.Spacing.xl)
                .padding(.bottom, Theme.Spacing.xl)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 20, coordinateSpace: .local)
                .onEnded { value in
                    let threshold: CGFloat = 40
                    if value.translation.width > threshold && currentStep > 0 {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            currentStep -= 1
                        }
                    } else if value.translation.width < -threshold && currentStep < steps.count - 1 {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            currentStep += 1
                        }
                    }
                }
        )
        .background(Theme.Colors.background.ignoresSafeArea())
    }

    private var grabBar: some View {
        Capsule()
            .fill(Theme.Colors.textTertiary.opacity(0.3))
            .frame(width: 36, height: 5)
    }

    private var bottomControls: some View {
        VStack(spacing: Theme.Spacing.md) {
            HStack(spacing: 8) {
                ForEach(0..<steps.count, id: \.self) { index in
                    Capsule()
                        .fill(index == currentStep ? tintColors.first! : Theme.Colors.surfaceSecondary)
                        .frame(width: index == currentStep ? 24 : 8, height: 8)
                        .animation(.easeInOut(duration: 0.25), value: currentStep)
                }
            }

            Button {
                if isLastStep {
                    dismiss()
                } else {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        currentStep += 1
                    }
                }
            } label: {
                Text(isLastStep ? String(localized: "Get Started", bundle: LanguageManager.bundle) : String(localized: "Next", bundle: LanguageManager.bundle))
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: tintColors,
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                    )
            }

            secondaryRow
                .frame(height: 20)
        }
    }

    private var iconSection: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [tintColors.first!.opacity(0.15), tintColors.first!.opacity(0.05)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 100, height: 100)

            if steps[currentStep].isAssetIcon {
                Image(steps[currentStep].icon)
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 44, height: 44)
                    .foregroundStyle(
                        LinearGradient(
                            colors: tintColors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .id(currentStep)
                    .transition(.opacity)
            } else {
                Image(systemName: steps[currentStep].icon)
                    .font(.system(size: 44, weight: .light))
                    .foregroundStyle(
                        LinearGradient(
                            colors: tintColors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .id(currentStep)
                    .transition(.opacity)
            }
        }
    }

    @ViewBuilder
    private var secondaryRow: some View {
        if currentStep == 0 {
            Button {
                dismiss()
            } label: {
                Text("Skip", bundle: LanguageManager.bundle)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
        } else if isLastStep {
            Button {
                withAnimation(.easeInOut(duration: 0.3)) {
                    currentStep -= 1
                }
            } label: {
                Text("Previous", bundle: LanguageManager.bundle)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
        } else {
            HStack(spacing: 0) {
                Button {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        currentStep -= 1
                    }
                } label: {
                    Text("Previous", bundle: LanguageManager.bundle)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }

                Rectangle()
                    .fill(Theme.Colors.textTertiary.opacity(0.3))
                    .frame(width: 1, height: 14)
                    .padding(.horizontal, 10)

                Button {
                    dismiss()
                } label: {
                    Text("Skip", bundle: LanguageManager.bundle)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var textSection: some View {
        VStack(spacing: Theme.Spacing.md) {
            Text(String(localized: String.LocalizationValue(steps[currentStep].title), bundle: LanguageManager.bundle))
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.textPrimary)
                .multilineTextAlignment(.center)
                .id("title-\(currentStep)")
                .transition(.opacity)

            Text(String(localized: String.LocalizationValue(steps[currentStep].body), bundle: LanguageManager.bundle))
                .font(Theme.Typography.body)
                .foregroundStyle(Theme.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .id("body-\(currentStep)")
                .transition(.opacity)
        }
    }
}
