import SwiftUI

enum Tab: String, CaseIterable {
    case home
    case prayer
    case quran
    case qibla
    case finance
    case settings

    var icon: String {
        switch self {
        case .home: return ""
        case .prayer: return "salah"
        case .quran: return "quran-01"
        case .qibla: return "Kaaba-02"
        case .finance: return "charity"
        case .settings: return "gearshape.fill"
        }
    }

    var isSystemIcon: Bool {
        self == .settings
    }

    var title: String {
        switch self {
        case .home: return "Home"
        case .prayer: return "Prayer"
        case .quran: return "Quran"
        case .qibla: return "Qibla"
        case .finance: return "Finance"
        case .settings: return "Settings"
        }
    }
}

struct MainTabView: View {
    @State private var selectedTab: Tab = .home
    @State private var isKeyboardVisible = false
    @Environment(PrayerTimesViewModel.self) private var prayerViewModel
    @Namespace private var animation
    private let audioPlayer = AudioPlayerManager.shared
    @State private var quranPath = NavigationPath()

    init() {
        UITabBar.appearance().isHidden = true

        let scrollEdge = UINavigationBarAppearance()
        scrollEdge.configureWithTransparentBackground()
        scrollEdge.shadowColor = .clear

        let standard = UINavigationBarAppearance()
        standard.configureWithDefaultBackground()
        standard.shadowColor = .clear

        UINavigationBar.appearance().scrollEdgeAppearance = scrollEdge
        UINavigationBar.appearance().standardAppearance = standard
        UINavigationBar.appearance().compactAppearance = standard
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selectedTab {
                case .home:
                    DashboardView(selectedTab: $selectedTab)
                case .prayer:
                    NavigationStack {
                        PrayerTimesView()
                    }
                case .quran:
                    NavigationStack(path: $quranPath) {
                        QuranView()
                            .navigationDestination(for: Surah.self) { surah in
                                SurahReaderView(surah: surah)
                            }
                    }
                case .qibla:
                    NavigationStack {
                        QiblaView()
                    }
                case .finance:
                    NavigationStack {
                        FinanceView()
                    }
                case .settings:
                    SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .ignoresSafeArea()

            if !isKeyboardVisible {
                VStack(spacing: 0) {
                    Spacer()
                    LinearGradient(
                        colors: [Theme.Colors.background.opacity(0), Theme.Colors.background.opacity(0.8), Theme.Colors.background],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 80)
                    .allowsHitTesting(false)
                }
                .ignoresSafeArea()

                VStack(spacing: 8) {
                    if selectedTab != .quran,
                       audioPlayer.currentAyahIndex != nil,
                       !audioPlayer.currentSurahName.isEmpty {
                        MiniPlayerView(
                            surahName: audioPlayer.currentSurahName,
                            ayahNumber: (audioPlayer.currentAyahIndex ?? 0) + 1,
                            isPlaying: audioPlayer.isPlaying,
                            onPlayPause: {
                                if audioPlayer.isPlaying {
                                    audioPlayer.pause()
                                } else {
                                    audioPlayer.resume()
                                }
                            },
                            onTap: {
                                if let surah = QuranService.shared.cachedSurahs.first(where: { $0.number == audioPlayer.currentSurahNumber }) {
                                    quranPath = NavigationPath()
                                    quranPath.append(surah)
                                }
                                selectedTab = .quran
                            }
                        )
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    liquidTabBar
                        .padding(.horizontal, 24)
                }
                .padding(.bottom, 24)
                .animation(.easeInOut(duration: 0.3), value: audioPlayer.currentAyahIndex != nil)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            if isKeyboardVisible {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Button {
                            UIApplication.shared.sendAction(
                                #selector(UIResponder.resignFirstResponder),
                                to: nil, from: nil, for: nil
                            )
                        } label: {
                            Text("OK")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 7)
                                .background(
                                    Capsule()
                                        .fill(Theme.Colors.primary.opacity(0.85))
                                        .shadow(color: Theme.Colors.primary.opacity(0.3), radius: 6, y: 2)
                                )
                        }
                        .padding(.trailing, 12)
                        .padding(.bottom, 6)
                    }
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: isKeyboardVisible)
        .onAppear {
            if prayerViewModel.hasSelectedMosque && prayerViewModel.prayers.isEmpty {
                prayerViewModel.loadPrayerTimes()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            isKeyboardVisible = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            isKeyboardVisible = false
        }
    }

    private var liquidTabBar: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases, id: \.rawValue) { tab in
                let isSelected = selectedTab == tab

                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7, blendDuration: 0.5)) {
                        selectedTab = tab
                    }
                } label: {
                    ZStack {
                        if isSelected {
                            Capsule(style: .continuous)
                                .fill(Theme.Colors.primary.opacity(0.15))
                                .matchedGeometryEffect(id: "ACTIVETAB", in: animation)
                                .shadow(color: Theme.Colors.primary.opacity(0.3), radius: 8, x: 0, y: 4)
                        }

                        if tab == .home {
                            HudaIconView(style: .dark, isLogoOnly: true, customColor: isSelected ? Theme.Colors.textPrimary : Theme.Colors.textSecondary.opacity(0.5))
                                .frame(width: 22, height: 22)
                                .offset(y: -2)
                                .scaleEffect(isSelected ? 1.1 : 1.0)
                        } else if tab.isSystemIcon {
                            Image(systemName: tab.icon)
                                .font(.system(size: 20, weight: isSelected ? .semibold : .medium))
                                .foregroundStyle(isSelected ? Theme.Colors.textPrimary : Theme.Colors.textSecondary.opacity(0.6))
                                .scaleEffect(isSelected ? 1.1 : 1.0)
                        } else {
                            Image(tab.icon)
                                .renderingMode(.template)
                                .resizable()
                                .interpolation(.high)
                                .antialiased(true)
                                .scaledToFit()
                                .frame(width: 22, height: 22)
                                .rotationEffect(.degrees(tab == .finance ? 180 : 0))
                                .foregroundStyle(isSelected ? Theme.Colors.textPrimary : Theme.Colors.textSecondary.opacity(0.6))
                                .scaleEffect(isSelected ? 1.1 : 1.0)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .contentShape(Rectangle())
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
        .background {
            ZStack {
                Capsule()
                    .fill(.ultraThinMaterial)

                Capsule()
                    .fill(isDarkTheme
                          ? Color(white: 0.08, opacity: 0.6)
                          : Color(white: 1.0, opacity: 0.55))

                Capsule()
                    .strokeBorder(
                        LinearGradient(
                            colors: isDarkTheme
                                ? [.white.opacity(0.3), .white.opacity(0.02), .white.opacity(0.1)]
                                : [.white.opacity(0.9), .white.opacity(0.2), .white.opacity(0.5)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: isDarkTheme ? 1 : 0.5
                    )

                Capsule()
                    .strokeBorder(
                        isDarkTheme ? Color.white.opacity(0.15) : Color.black.opacity(0.06),
                        lineWidth: 0.5
                    )
            }
        }
        .shadow(color: .black.opacity(isDarkTheme ? 0.4 : 0.1), radius: isDarkTheme ? 30 : 20, x: 0, y: 15)
        .shadow(color: Theme.Colors.primary.opacity(isDarkTheme ? 0.1 : 0.05), radius: 10, x: 0, y: 5)
    }
    
    @Environment(\.colorScheme) private var colorScheme
    private var isDarkTheme: Bool { colorScheme == .dark }
}
