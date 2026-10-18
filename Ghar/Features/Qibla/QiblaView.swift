import SwiftUI
import CoreLocation

struct QiblaView: View {
    @State private var viewModel = QiblaViewModel()
    @State private var showOnboarding = false
    @AppStorage("hasSeenQiblaOnboarding") private var hasSeenQiblaOnboarding = false

    var body: some View {
        ZStack {
            dynamicBackground

            if viewModel.locationDeclined {
                emptyStateView
            } else if !viewModel.isLocationAuthorized {
                permissionRequestView
            } else {
                compassContentView
            }
        }
        .navigationTitle(String(localized: "Qibla", bundle: LanguageManager.bundle))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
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
        }
        .onAppear {
            viewModel.onAppear()
            if !hasSeenQiblaOnboarding {
                showOnboarding = true
                hasSeenQiblaOnboarding = true
            }
        }
        .onDisappear {
            viewModel.onDisappear()
        }
        .onChange(of: viewModel.heading) { _, _ in
            viewModel.triggerHapticsIfAligned()
        }
        .sheet(isPresented: $showOnboarding) {
            QiblaOnboardingView()
        }
    }

    private var dynamicBackground: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            
            if viewModel.isAligned {
                RadialGradient(
                    colors: [Theme.Colors.accentWarm.opacity(0.15), .clear],
                    center: .center,
                    startRadius: 50,
                    endRadius: 350
                )
                .ignoresSafeArea()
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.8), value: viewModel.isAligned)
    }

    private var compassContentView: some View {
        ZStack {
            VStack {
                locationContextHeader
                    .padding(.top, Theme.Spacing.xl)
                Spacer()
            }
            
            CompassDial(
                heading: viewModel.heading,
                qiblaDirection: viewModel.qiblaDirection,
                isAligned: viewModel.isAligned
            )
            .offset(y: -20)
        }
    }
    
    private var locationContextHeader: some View {
        VStack(spacing: 4) {
            Text(viewModel.locationName)
                .font(Theme.Typography.title2)
                .foregroundStyle(Theme.Colors.textPrimary)
                .multilineTextAlignment(.center)
            
            Text(viewModel.distanceString.isEmpty ? String(localized: "Calculating distance…", bundle: LanguageManager.bundle) : "\(viewModel.distanceString) \(String(localized: "to Kaaba", bundle: LanguageManager.bundle))")
                .font(Theme.Typography.subheadline)
                .foregroundStyle(viewModel.isAligned ? Theme.Colors.accentWarm : Theme.Colors.textSecondary)
                .contentTransition(.numericText())
        }
        .padding(.vertical, 14)
        .padding(.horizontal, Theme.Spacing.xl)
        .background(
            ZStack {
                Capsule()
                    .fill(Color(UIColor.secondarySystemGroupedBackground))
                
                Capsule()
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Theme.Colors.glassBorderBright,
                                Theme.Colors.glassBorderFaint,
                                Theme.Colors.glassBorderMid
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.5
                    )
            }
        )
        .shadow(
            color: viewModel.isAligned ? Theme.Colors.accentWarm.opacity(0.2) : .black.opacity(0.05),
            radius: viewModel.isAligned ? 25 : 10,
            x: 0,
            y: viewModel.isAligned ? 0 : 5
        )
        .animation(.easeInOut(duration: 0.5), value: viewModel.isAligned)
    }

    private var permissionRequestView: some View {
        VStack(spacing: Theme.Spacing.xl) {
            ZStack {
                Circle()
                    .fill(Theme.Colors.primary.opacity(0.1))
                    .frame(width: 100, height: 100)
                
                Image(systemName: "location.circle.fill")
                    .font(.system(size: 45))
                    .foregroundStyle(Theme.Colors.primary)
            }
            
            VStack(spacing: 12) {
                Text("Location Required", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.title2)
                    .foregroundStyle(Theme.Colors.textPrimary)
                
                Text("We need your location to calculate the exact direction of the Qibla from where you are.", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Theme.Spacing.md)
            }
            
            Button(action: {
                viewModel.requestPermission()
            }) {
                Text("Continue", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(Theme.Colors.primary)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg))
                    .shadow(color: Theme.Colors.primary.opacity(0.3), radius: 10, x: 0, y: 5)
            }
            .padding(.horizontal, Theme.Spacing.lg)
        }
        .padding(.vertical, Theme.Spacing.xxl)
        .padding(.horizontal, Theme.Spacing.lg)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.xl)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
                .shadow(color: .black.opacity(0.05), radius: 20, y: 10)
        )
        .padding(Theme.Spacing.lg)
    }

    private var emptyStateView: some View {
        VStack(spacing: Theme.Spacing.xl) {
            ZStack {
                Circle()
                    .fill(Theme.Colors.error.opacity(0.1))
                    .frame(width: 100, height: 100)
                
                Image(systemName: "location.slash.circle.fill")
                    .font(.system(size: 45))
                    .foregroundStyle(Theme.Colors.error)
            }
            
            VStack(spacing: 12) {
                Text("Location Denied", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.title2)
                    .foregroundStyle(Theme.Colors.textPrimary)
                
                Text("Ghar cannot point you to Mecca without knowing your current location.", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Theme.Spacing.md)
            }
            
            Button(action: {
                viewModel.openSettings()
            }) {
                Text("Open Settings", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(Theme.Colors.primary)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg))
                    .shadow(color: Theme.Colors.primary.opacity(0.3), radius: 10, x: 0, y: 5)
            }
            .padding(.horizontal, Theme.Spacing.lg)
        }
        .padding(.vertical, Theme.Spacing.xxl)
        .padding(.horizontal, Theme.Spacing.lg)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.xl)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
                .shadow(color: .black.opacity(0.05), radius: 20, y: 10)
        )
        .padding(Theme.Spacing.lg)
    }
}

#Preview {
    NavigationStack {
        QiblaView()
    }
}
