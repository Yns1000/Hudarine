import SwiftUI

struct TasbihView: View {
    @State private var viewModel = TasbihViewModel()
    @State private var pulseScale: CGFloat = 1.0
    @State private var showOnboarding = false
    @AppStorage("hasSeenTasbihOnboarding") private var hasSeenTasbihOnboarding = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Spacing.md) {
                dhikrHeader
                    .padding(.top, Theme.Spacing.sm)

                counterRing

                tapButton

                bottomControls

                if viewModel.totalSessions > 0 {
                    statsCard
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.bottom, 90)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.Colors.background.ignoresSafeArea())
        .navigationTitle(String(localized: "Tasbih", bundle: LanguageManager.bundle))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    showOnboarding = true
                } label: {
                    Image(systemName: "info.circle")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.Colors.primary)
                        .frame(width: 34, height: 34)
                        .background(Theme.Colors.primary.opacity(0.1))
                        .clipShape(Circle())
                }
            }

            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    ForEach(Array(viewModel.targets.enumerated()), id: \.offset) { index, target in
                        Button {
                            viewModel.targetIndex = index
                            viewModel.reset()
                        } label: {
                            HStack {
                                Text("\(target)")
                                if viewModel.targetIndex == index {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "target")
                            .font(.system(size: 14, weight: .semibold))
                        Text("\(viewModel.currentTarget)")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(Theme.Colors.primary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Theme.Colors.primary.opacity(0.1))
                    .clipShape(Capsule())
                }
            }
        }
        .onAppear {
            if !hasSeenTasbihOnboarding {
                showOnboarding = true
                hasSeenTasbihOnboarding = true
            }
        }
        .sheet(isPresented: $showOnboarding) {
            TasbihOnboardingView()
        }
    }

    private var dhikrHeader: some View {
        VStack(spacing: Theme.Spacing.xs) {
            HStack {
                Button { viewModel.previousDhikr() } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .frame(width: 34, height: 34)
                        .background(Theme.Colors.surfaceSecondary)
                        .clipShape(Circle())
                }

                Spacer()

                VStack(spacing: 4) {
                    Text(viewModel.currentDhikr.arabic)
                        .font(.system(size: 26, weight: .bold, design: .serif))
                        .foregroundStyle(Theme.Colors.textPrimary)
                        .multilineTextAlignment(.center)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)

                    Text(viewModel.currentDhikr.transliteration)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.primary)

                    Text(String(localized: String.LocalizationValue(viewModel.currentDhikr.meaning), bundle: LanguageManager.bundle))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
                .frame(maxWidth: .infinity)

                Spacer()

                Button { viewModel.nextDhikr() } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .frame(width: 34, height: 34)
                        .background(Theme.Colors.surfaceSecondary)
                        .clipShape(Circle())
                }
            }
        }
        .padding(Theme.Spacing.md)
        .glassCard()
    }

    private var counterRing: some View {
        ZStack {
            Circle()
                .stroke(Theme.Colors.surfaceSecondary, lineWidth: 6)
                .frame(width: 170, height: 170)

            Circle()
                .trim(from: 0, to: viewModel.progress)
                .stroke(
                    LinearGradient(
                        colors: viewModel.isComplete
                            ? [Theme.Colors.accentWarm, Theme.Colors.secondary]
                            : [Theme.Colors.primary, Theme.Colors.primaryLight],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: 6, lineCap: .round)
                )
                .frame(width: 170, height: 170)
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.4, dampingFraction: 0.7), value: viewModel.progress)

            VStack(spacing: 2) {
                Text("\(viewModel.count)")
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .foregroundStyle(viewModel.isComplete ? Theme.Colors.accentWarm : Theme.Colors.textPrimary)
                    .contentTransition(.numericText(value: Double(viewModel.count)))
                    .animation(.spring(response: 0.3, dampingFraction: 0.8), value: viewModel.count)

                Text("/ \(viewModel.currentTarget)")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }

            if viewModel.isComplete {
                Circle()
                    .stroke(Theme.Colors.accentWarm.opacity(0.3), lineWidth: 2)
                    .frame(width: 190, height: 190)
                    .scaleEffect(pulseScale)
                    .opacity(2 - pulseScale)
                    .onAppear {
                        withAnimation(.easeOut(duration: 1.5).repeatForever(autoreverses: false)) {
                            pulseScale = 2.0
                        }
                    }
                    .onDisappear { pulseScale = 1.0 }
            }
        }
        .padding(.vertical, Theme.Spacing.sm)
    }

    private var tapButton: some View {
        Button {
            withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) {
                viewModel.tap()
            }
        } label: {
            ZStack {
                Circle()
                    .fill(
                        viewModel.isComplete
                            ? LinearGradient(colors: [Theme.Colors.accentWarm, Theme.Colors.secondary], startPoint: .topLeading, endPoint: .bottomTrailing)
                            : LinearGradient(colors: [Theme.Colors.primary, Theme.Colors.primaryLight], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .frame(width: 80, height: 80)
                    .shadow(color: (viewModel.isComplete ? Theme.Colors.accentWarm : Theme.Colors.primary).opacity(0.4), radius: 16, y: 6)

                if viewModel.isComplete {
                    Image(systemName: "checkmark")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(.white)
                } else {
                    VStack(spacing: 2) {
                        Image(systemName: "hand.tap.fill")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(.white)
                        Text("Tap", bundle: LanguageManager.bundle)
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
            }
        }
        .buttonStyle(TapButtonStyle())
        .disabled(viewModel.isComplete)
    }

    private var bottomControls: some View {
        HStack(spacing: Theme.Spacing.md) {
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    viewModel.reset()
                }
                pulseScale = 1.0
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 13, weight: .semibold))
                    Text("Reset", bundle: LanguageManager.bundle)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(Theme.Colors.textSecondary)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(Theme.Colors.surfaceSecondary)
                .clipShape(Capsule())
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(viewModel.totalCount) \(String(localized: "total", bundle: LanguageManager.bundle))")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textSecondary)
                Text("\(viewModel.totalSessions) \(String(localized: "sessions", bundle: LanguageManager.bundle))")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
        }
    }

    private var statsCard: some View {
        HStack(spacing: 0) {
            statItem(
                value: "\(viewModel.totalCount)",
                label: String(localized: "Total Dhikr", bundle: LanguageManager.bundle),
                icon: "heart.fill",
                color: Theme.Colors.primary
            )

            Rectangle()
                .fill(Theme.Colors.surfaceSecondary)
                .frame(width: 1, height: 36)

            statItem(
                value: "\(viewModel.totalSessions)",
                label: String(localized: "Sessions", bundle: LanguageManager.bundle),
                icon: "checkmark.seal.fill",
                color: Theme.Colors.secondary
            )

            Rectangle()
                .fill(Theme.Colors.surfaceSecondary)
                .frame(width: 1, height: 36)

            statItem(
                value: "\(viewModel.currentTarget)",
                label: String(localized: "Target", bundle: LanguageManager.bundle),
                icon: "target",
                color: Theme.Colors.accentWarm
            )
        }
        .padding(.vertical, 14)
        .glassCard(radius: Theme.Radius.lg, padding: 0)
    }

    private func statItem(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(color)

            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.textPrimary)

            Text(label)
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.Colors.textTertiary)
        }
        .frame(maxWidth: .infinity)
    }
}

struct TapButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.9 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: configuration.isPressed)
    }
}
