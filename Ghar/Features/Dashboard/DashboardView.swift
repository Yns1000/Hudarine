import SwiftUI
import SwiftData
import Combine

struct DashboardView: View {
    @Binding var selectedTab: Tab
    @State private var viewModel = DashboardViewModel()
    @State private var qadaVM = MissedPrayersViewModel()
    @State private var fastingVM = FastingViewModel()
    @State private var sunnahVM: SunnahViewModel?
    @State private var asmaVM = AsmaViewModel()
    @Environment(\.modelContext) private var modelContext
    @State private var todayEvent: String?
    @State private var dailyHadith: DailyLibraryHadith?
    @State private var showAddSunnah = false
    @State private var navigateToQada = false
    @State private var navigateToFasting = false
    @State private var navigateToTasbih = false
    @State private var navigateToHadith = false
    @State private var navigateToCalendar = false
    @State private var navigateToFinance = false
    @State private var showAboutSheet = false
    @State private var isBentoEditing = false
    @State private var showDashboardOnboarding = false
    @State private var notifHadithTarget: NotifHadithTarget?

    private struct NotifHadithTarget: Identifiable, Hashable {
        let collection: HadithCollection
        let section: Int
        let number: Double
        var id: String { "\(collection.id)-\(section)-\(number)" }
    }
    @AppStorage("hasSeenDashboardOnboarding") private var hasSeenDashboardOnboarding = false
    @Environment(\.colorScheme) private var colorScheme
    @Environment(PrayerTimesViewModel.self) private var prayerViewModel

    private let accumulationTimer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Spacing.lg) {
                    headerSection
                        .padding(.horizontal, Theme.Spacing.md)

                    if prayerViewModel.proximityService.shouldShowBanner {
                        MosqueDistanceBanner(
                            distance: prayerViewModel.proximityService.formattedDistance,
                            onChangeMosque: { selectedTab = .prayer },
                            onDismiss: {
                                withAnimation(.easeOut(duration: 0.25)) {
                                    prayerViewModel.proximityService.dismissBanner()
                                }
                            }
                        )
                        .padding(.horizontal, Theme.Spacing.md)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    DashboardHeroCard(
                        prayerViewModel: prayerViewModel,
                        todayEvent: todayEvent,
                        onOpenPrayer: { selectedTab = .prayer }
                    )
                    .padding(.horizontal, Theme.Spacing.md)

                    quickActionsRow

                    if let daysUntilRamadan = viewModel.daysUntilRamadan {
                        ramadanBanner(daysRemaining: daysUntilRamadan)
                            .padding(.horizontal, Theme.Spacing.md)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }


                    hadithSection
                        .padding(.horizontal, Theme.Spacing.md)

                    DashboardBentoSection(
                        viewModel: viewModel,
                        fastingVM: fastingVM,
                        sunnahVM: sunnahVM,
                        asmaVM: asmaVM,
                        isEditing: $isBentoEditing
                    )
                    .padding(.horizontal, Theme.Spacing.md)

                    QadaTrackerRow(qadaVM: qadaVM)
                        .padding(.horizontal, Theme.Spacing.md)

                    FastingTrackerRow(fastingVM: fastingVM)
                        .padding(.horizontal, Theme.Spacing.md)

                    DashboardFeaturesGrid(
                        viewModel: viewModel,
                        selectedTab: $selectedTab
                    )
                    .padding(.horizontal, Theme.Spacing.md)
                }
                .padding(.bottom, 100)
            }
            .background(
                LinearGradient(
                    colors: [Theme.Colors.primaryLight.opacity(0.15), Theme.Colors.background],
                    startPoint: .top,
                    endPoint: .center
                )
                .ignoresSafeArea()
            )
            .navigationBarHidden(true)
            .navigationDestination(for: DashboardViewModel.Destination.self) { destination in
                destinationView(for: destination)
            }
            .navigationDestination(for: Surah.self) { surah in
                SurahReaderView(surah: surah)
            }
            .navigationDestination(item: $notifHadithTarget) { target in
                HadithReaderView(
                    collection: target.collection,
                    section: HadithSectionInfo(
                        number: target.section,
                        name: target.collection.localizedName,
                        firstNumber: 0,
                        lastNumber: 0
                    ),
                    scrollTarget: target.number
                )
            }
            .onReceive(NotificationCenter.default.publisher(for: .openQadaRequest)) { _ in
                navigateToQada = true
            }
            .onReceive(NotificationCenter.default.publisher(for: .openHadithRequest)) { _ in
                consumePendingHadithTap()
            }
            .onAppear {
                consumePendingHadithTap()
                if sunnahVM == nil {
                    sunnahVM = SunnahViewModel(modelContext: modelContext)
                }
                qadaVM.processAutoAccumulation(currentPrayers: prayerViewModel.prayers)
                prayerViewModel.checkMosqueProximity()

                if !hasSeenDashboardOnboarding {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                        showDashboardOnboarding = true
                    }
                }
            }
            .task {
                await loadTodayEvent()
                dailyHadith = await HadithService.shared.dailyLibraryHadith()
            }
            .onReceive(accumulationTimer) { _ in
                qadaVM.processAutoAccumulation(currentPrayers: prayerViewModel.prayers)
            }
            .sheet(isPresented: $showDashboardOnboarding) {
                DashboardOnboardingView()
                    .presentationDetents([.large])
                    .onDisappear {
                        hasSeenDashboardOnboarding = true
                    }
            }
            .sheet(isPresented: $showAboutSheet) {
                AboutGharSheet()
                    .presentationDetents([.large])
            }
            .sheet(isPresented: $showAddSunnah) {
                NavigationStack {
                    SunnahTrackerView()
                }
                .presentationDetents([.large])
            }
            .navigationDestination(isPresented: $navigateToQada) {
                MissedPrayersView()
            }
            .navigationDestination(isPresented: $navigateToFasting) {
                FastingTrackerView()
            }
            .navigationDestination(isPresented: $navigateToTasbih) {
                TasbihView()
            }
            .navigationDestination(isPresented: $navigateToHadith) {
                HadithLibraryView()
            }
            .navigationDestination(isPresented: $navigateToCalendar) {
                HijriCalendarView()
            }
            .navigationDestination(isPresented: $navigateToFinance) {
                FinanceView()
            }
        }
    }

    private var headerSection: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.greeting)
                    .font(Theme.Typography.title)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text(Date.now, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .textCase(.uppercase)
                    .foregroundStyle(Theme.Colors.textTertiary)
                    .tracking(1.2)
            }

            Spacer()

            HStack(spacing: 8) {
                Button {
                    showDashboardOnboarding = true
                } label: {
                    Image(systemName: "info.circle")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .frame(width: 38, height: 38)
                        .background(
                            Circle()
                                .fill(Color(UIColor.secondarySystemGroupedBackground))
                        )
                }

                Button {
                    showAboutSheet = true
                } label: {
                    HStack(spacing: 6) {
                        GharIconView(style: .tinted, customColor: colorScheme == .dark ? .white : .black)
                            .frame(width: 22, height: 22)

                        Text("Ghar")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.Colors.textSecondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        Capsule()
                            .fill(Color(UIColor.secondarySystemGroupedBackground))
                    )
                }
            }
            .padding(.top, 6)
        }
        .padding(.top, Theme.Spacing.md)
    }

    private var quickActionsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                if viewModel.showFridayCard {
                    QuickActionButton(
                        icon: "book.closed.fill",
                        title: String(localized: "Al-Kahf", bundle: LanguageManager.bundle),
                        color: Theme.Colors.secondary
                    ) {
                        NotificationCenter.default.post(
                            name: .openSurahRequest,
                            object: nil,
                            userInfo: ["number": 18]
                        )
                    }
                }

                if fastingVM.isRamadan {
                    QuickActionButton(
                        icon: "moon.stars.fill",
                        title: String(localized: "Fasting", bundle: LanguageManager.bundle),
                        color: Theme.Colors.primary
                    ) {
                        navigateToFasting = true
                    }
                }

                QuickActionButton(
                    icon: "heart.fill",
                    title: String(localized: "Sadaqah", bundle: LanguageManager.bundle),
                    color: Theme.Colors.accentWarm
                ) {
                    navigateToFinance = true
                }

                QuickActionButton(
                    icon: "book.fill",
                    title: String(localized: "Quran", bundle: LanguageManager.bundle),
                    color: Theme.Colors.secondary
                ) {
                    selectedTab = .quran
                }

                QuickActionButton(
                    icon: "circle.dotted.circle",
                    title: String(localized: "Tasbih", bundle: LanguageManager.bundle),
                    color: Theme.Colors.accentWarm
                ) {
                    navigateToTasbih = true
                }

                QuickActionButton(
                    icon: "quote.opening",
                    title: String(localized: "Hadith", bundle: LanguageManager.bundle),
                    color: Theme.Colors.secondary
                ) {
                    navigateToHadith = true
                }

                QuickActionButton(
                    icon: "clock.arrow.circlepath",
                    title: String(localized: "Qada", bundle: LanguageManager.bundle),
                    color: Theme.Colors.accentWarm
                ) {
                    navigateToQada = true
                }

                QuickActionButton(
                    icon: "calendar.badge.checkmark",
                    title: String(localized: "Calendar", bundle: LanguageManager.bundle),
                    color: Theme.Colors.secondary
                ) {
                    navigateToCalendar = true
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
        }
    }

    private func consumePendingHadithTap() {
        guard let tap = HadithNotificationManager.shared.pendingTap,
              let collection = HadithCollection.all.first(where: { $0.id == tap.collectionId }) else { return }
        HadithNotificationManager.shared.pendingTap = nil
        notifHadithTarget = NotifHadithTarget(collection: collection, section: tap.section, number: tap.number)
    }

    @ViewBuilder
    private var hadithSection: some View {
        if let daily = dailyHadith {
            NavigationLink {
                HadithReaderView(
                    collection: daily.collection,
                    section: HadithSectionInfo(
                        number: daily.sectionNumber,
                        name: daily.collection.localizedName,
                        firstNumber: 0,
                        lastNumber: 0
                    ),
                    scrollTarget: daily.hadith.number
                )
            } label: {
                HadithOfTheDayCard(
                    arabic: daily.hadith.arabicText,
                    translation: daily.hadith.translationText,
                    source: "\(daily.collection.localizedName) · \(daily.hadith.displayNumber)",
                    credit: "via hadith-api",
                    showsChevron: true
                )
            }
            .buttonStyle(.plain)
        }
    }

    private func ramadanBanner(daysRemaining: Int) -> some View {
        Button {
            navigateToFasting = true
        } label: {
            HStack(spacing: Theme.Spacing.md) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: 44, height: 44)

                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Ramadan is coming", bundle: LanguageManager.bundle)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Text("\(daysRemaining) \(String(localized: "days left, prepare your fasts", bundle: LanguageManager.bundle))")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.8))
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white.opacity(0.7))
            }
            .padding(Theme.Spacing.md)
            .background(
                LinearGradient(
                    colors: [Theme.Colors.secondary, Theme.Colors.accentWarm],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous))
            .shadow(color: Theme.Colors.accentWarm.opacity(0.3), radius: 12, x: 0, y: 6)
        }
        .buttonStyle(.plain)
    }

    private func loadTodayEvent() async {
        let hijri = Calendar(identifier: .islamicUmmAlQura)
        let month = hijri.component(.month, from: HijriDateHelper.adjusted())
        let day = hijri.component(.day, from: HijriDateHelper.adjusted())
        let events = await IslamicCalendarService.shared.fetchSpecialDays()
        await MainActor.run {
            todayEvent = events.first { $0.month == month && $0.day == day }?.name
        }
    }

    @ViewBuilder
    private func destinationView(for destination: DashboardViewModel.Destination) -> some View {
        switch destination {
        case .prayerTimes:
            PrayerTimesView()
        case .qibla:
            QiblaView()
        case .duaAssistant:
            DuaLibraryView()
        case .sunnahTracker:
            SunnahTrackerView()
        case .quran:
            QuranView()
        case .finance:
            FinanceView()
        case .missedPrayers:
            MissedPrayersView()
        case .fastingTracker:
            FastingTrackerView()
        case .hijriCalendar:
            HijriCalendarView()
        case .asmaAlHusna:
            AsmaView()
        case .tasbih:
            TasbihView()
        case .prophetStories:
            ProphetStoriesListView()
        case .guides:
            GuidesListView()
        case .hadithLibrary:
            HadithLibraryView()
        }
    }
}

#Preview {
    DashboardView(selectedTab: .constant(.home))
        .environment(PrayerTimesViewModel())
}
