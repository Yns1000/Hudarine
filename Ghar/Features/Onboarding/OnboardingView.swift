import SwiftUI
import CoreLocation

struct OnboardingView: View {
    @State private var viewModel = OnboardingViewModel()
    @State private var currentTab = 0
    @State private var showMosqueSearch = false
    @Environment(PrayerTimesViewModel.self) private var prayerViewModel
    
    var body: some View {
        ZStack {
            Theme.Colors.background.ignoresSafeArea()
            
            Circle()
                .fill(Theme.Colors.accent)
                .frame(width: 300, height: 300)
                .blur(radius: 80)
                .offset(x: currentTab == 0 ? 150 : (currentTab == 1 ? -150 : 0),
                        y: currentTab == 0 ? -200 : (currentTab == 1 ? 200 : -100))
                .opacity(0.3)
                .animation(.easeInOut(duration: 1.0), value: currentTab)
            
            TabView(selection: $currentTab) {
                welcomePage
                    .tag(0)
                
                permissionsPage
                    .tag(1)
                
                mosqueSetupPage
                    .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut, value: currentTab)
            
            VStack {
                Spacer()
                HStack(spacing: 8) {
                    ForEach(0..<3) { index in
                        Circle()
                            .fill(currentTab == index ? Theme.Colors.primary : Theme.Colors.textSecondary.opacity(0.3))
                            .frame(width: 8, height: 8)
                            .scaleEffect(currentTab == index ? 1.2 : 1.0)
                            .animation(.spring(), value: currentTab)
                    }
                }
                .padding(.bottom, 40)
            }
        }
    }
    
    private var welcomePage: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()
            
            ZStack {
                Circle()
                    .fill(Theme.Colors.accentWarm.opacity(0.3))
                    .frame(width: 140, height: 140)
                    .blur(radius: 40)
                    .offset(y: 20)

                GharIconView(style: .dark, isLogoOnly: true, customColor: Theme.Colors.accent)
                    .frame(width: 160, height: 160)
                    .shadow(color: Theme.Colors.accent.opacity(0.4), radius: 20, x: 0, y: 10)
            }
            
            VStack(spacing: Theme.Spacing.sm) {
                Text("Welcome to Ghar", bundle: LanguageManager.bundle)
                    .font(.system(size: 32, weight: .bold, design: .serif))
                    .foregroundStyle(Theme.Colors.textPrimary)
                
                Text("Your premium companion for daily prayers, Qibla alignment, and spiritual tracking.", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Theme.Spacing.xl)
            }
            
            Spacer()
            
            Button {
                withAnimation { currentTab = 1 }
            } label: {
                Text("Get Started", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Theme.Colors.primary)
                    .clipShape(Capsule())
                    .padding(.horizontal, Theme.Spacing.xl)
                    .shadow(color: Theme.Colors.primary.opacity(0.3), radius: 10, y: 5)
            }
            .padding(.bottom, 80)
        }
    }
    
    private var permissionsPage: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()
            
            Image(systemName: "bell.and.waves.left.and.right.fill")
                .font(.system(size: 60))
                .foregroundStyle(Theme.Colors.secondary)
                .padding(.bottom, Theme.Spacing.md)
            
            VStack(spacing: Theme.Spacing.sm) {
                Text("Stay Connected", bundle: LanguageManager.bundle)
                    .font(.system(size: 28, weight: .bold, design: .serif))
                    .foregroundStyle(Theme.Colors.textPrimary)
                
                Text("Enable location to find precise prayer times and notifications so you never miss a Salah.", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Theme.Spacing.xl)
            }
            
            VStack(spacing: Theme.Spacing.md) {
                permissionRow(
                    title: String(localized: "Location Access", bundle: LanguageManager.bundle),
                    subtitle: String(localized: "For your mosque's exact prayer times.", bundle: LanguageManager.bundle),
                    icon: "location.fill",
                    color: Theme.Colors.primary,
                    isGranted: viewModel.locationPermissionStatus == .authorizedWhenInUse || viewModel.locationPermissionStatus == .authorizedAlways
                )

                permissionRow(
                    title: String(localized: "Push Notifications", bundle: LanguageManager.bundle),
                    subtitle: String(localized: "For the adhan and prayer reminders.", bundle: LanguageManager.bundle),
                    icon: "app.badge.fill",
                    color: Theme.Colors.accentWarm,
                    isGranted: viewModel.hasPushNotifications
                )
            }
            .padding(.horizontal, Theme.Spacing.xl)
            .padding(.top, Theme.Spacing.md)

            Spacer()

            Button {
                viewModel.requestPendingPermissions()
                withAnimation { currentTab = 2 }
            } label: {
                Text("Next", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Theme.Colors.primary)
                    .clipShape(Capsule())
                    .padding(.horizontal, Theme.Spacing.xl)
            }
            .padding(.bottom, 80)
        }
    }

    private func permissionRow(title: String, subtitle: String, icon: String, color: Color, isGranted: Bool) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            ZStack {
                Circle()
                    .fill(isGranted ? Theme.Colors.success.opacity(0.15) : color.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: isGranted ? "checkmark" : icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(isGranted ? Theme.Colors.success : color)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.textPrimary)
                Text(subtitle)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
        .padding(Theme.Spacing.md)
        .background(Theme.Colors.surfaceSecondary.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                .strokeBorder(isGranted ? Theme.Colors.success.opacity(0.3) : Theme.Colors.divider, lineWidth: 0.5)
        )
    }
    
    private var mosqueSetupPage: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()
            
            Image("mosque-02")
                .renderingMode(.template)
                .resizable()
                .interpolation(.high)
                .antialiased(true)
                .scaledToFit()
                .frame(width: 66, height: 66)
                .foregroundStyle(Theme.Colors.primaryDark)
                .padding(.bottom, Theme.Spacing.md)

            VStack(spacing: Theme.Spacing.sm) {
                Text("Your Local Mosque", bundle: LanguageManager.bundle)
                    .font(.system(size: 28, weight: .bold, design: .serif))
                    .foregroundStyle(Theme.Colors.textPrimary)
                
                Text("Connect to your Mawaqit mosque to receive accurate, synchronized prayer schedules.", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Theme.Spacing.xl)
            }
            
            if !prayerViewModel.mosqueName.isEmpty {
                HStack(spacing: Theme.Spacing.md) {
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.Colors.success).font(.title2)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(prayerViewModel.displayMosqueName)
                            .font(Theme.Typography.headline)
                            .foregroundStyle(Theme.Colors.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("Connected Successfully", bundle: LanguageManager.bundle)
                            .font(Theme.Typography.caption)
                            .foregroundStyle(Theme.Colors.success)
                    }
                    Spacer()
                    Button {
                        showMosqueSearch = true
                    } label: {
                        Text("Change", bundle: LanguageManager.bundle)
                            .font(Theme.Typography.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(Theme.Colors.primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Theme.Colors.primary.opacity(0.1))
                            .clipShape(Capsule())
                    }
                }
                .padding(Theme.Spacing.md)
                .background(Theme.Colors.surfaceSecondary.opacity(0.5))
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
                .padding(.horizontal, Theme.Spacing.xl)
                .transition(.scale)
            } else {
                Button {
                    showMosqueSearch = true
                } label: {
                    HStack {
                        Image(systemName: "magnifyingglass")
                        Text("Search for a Mosque", bundle: LanguageManager.bundle)
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.primary)
                    .padding(Theme.Spacing.md)
                    .background(Theme.Colors.primary.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg))
                }
                .padding(.horizontal, Theme.Spacing.xl)
                .padding(.top, Theme.Spacing.md)
                .buttonStyle(.plain)
            }
            
            Spacer()
            
            Button {
                viewModel.completeOnboarding()
            } label: {
                Text(!prayerViewModel.mosqueName.isEmpty ? String(localized: "Finish", bundle: LanguageManager.bundle) : String(localized: "Skip for now", bundle: LanguageManager.bundle))
                    .font(Theme.Typography.headline)
                    .foregroundStyle(!prayerViewModel.mosqueName.isEmpty ? .white : Theme.Colors.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(!prayerViewModel.mosqueName.isEmpty ? Theme.Colors.primary : Theme.Colors.surface)
                    .clipShape(Capsule())
                    .padding(.horizontal, Theme.Spacing.xl)
            }
            .padding(.bottom, 80)
        }
        .sheet(isPresented: $showMosqueSearch) {
            MosqueSearchView(viewModel: prayerViewModel)
        }
    }
}

#Preview {
    let vm = PrayerTimesViewModel()
    return OnboardingView()
        .environment(vm)
}
