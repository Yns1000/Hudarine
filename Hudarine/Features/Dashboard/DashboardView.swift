import SwiftUI
import Combine
import UniformTypeIdentifiers

struct DashboardView: View {
    @Binding var selectedTab: Tab
    @State private var viewModel = DashboardViewModel()
    @State private var qadaVM = MissedPrayersViewModel()
    @State private var fastingVM = FastingViewModel()
    @State private var sunnahVM: SunnahViewModel?
    @State private var asmaVM = AsmaViewModel()
    @Environment(\.modelContext) private var modelContext
    @State private var isEditing = false
    @State private var draggedItem: DashboardViewModel.Feature?
    @State private var todayEvent: String?
    @State private var showAddSunnah = false
    @State private var navigateToQada = false
    @State private var navigateToFasting = false
    @State private var showAboutSheet = false
    @State private var isBentoEditing = false
    @State private var showDashboardOnboarding = false
    @AppStorage("hasSeenDashboardOnboarding") private var hasSeenDashboardOnboarding = false
    @Environment(\.colorScheme) private var colorScheme
    @Environment(PrayerTimesViewModel.self) private var prayerViewModel

    private let accumulationTimer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
    ]

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Spacing.lg) {
                    headerSection
                        .padding(.horizontal, Theme.Spacing.md)

                    heroSection
                        .padding(.horizontal, Theme.Spacing.md)

                    quickActionsRow

                    if viewModel.isFriday {
                        FridaySpecialCard(
                            onReadKahf: {
                                selectedTab = .quran
                            },
                            onSunnahReminders: {
                                selectedTab = .home
                                showAddSunnah = true
                            }
                        )
                        .padding(.horizontal, Theme.Spacing.md)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    bentoSection
                        .padding(.horizontal, 20)

                    if qadaVM.hasData {
                        qadaWidget
                            .padding(.horizontal, Theme.Spacing.md)
                    }

                    if fastingVM.hasData || fastingVM.isRamadan {
                        fastingWidget
                            .padding(.horizontal, Theme.Spacing.md)
                    }

                    HStack {
                        Text("All Features")
                            .font(Theme.Typography.title2)
                            .foregroundStyle(Theme.Colors.textPrimary)

                        Spacer()

                        Button(action: {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                isEditing.toggle()
                            }
                        }) {
                            Text(isEditing ? "Done" : "Edit")
                                .font(Theme.Typography.callout)
                                .foregroundStyle(Theme.Colors.primary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Theme.Colors.primary.opacity(0.1))
                                .clipShape(Capsule())
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.md)

                    featuresGrid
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
            .onAppear {
                if sunnahVM == nil {
                    sunnahVM = SunnahViewModel(modelContext: modelContext)
                }
                qadaVM.processAutoAccumulation(currentPrayers: prayerViewModel.prayers)
            }
            .task {
                await loadTodayEvent()
            }
            .sheet(isPresented: $showDashboardOnboarding) {
                DashboardOnboardingView()
                    .presentationDetents([.large])
                    .onDisappear {
                        hasSeenDashboardOnboarding = true
                    }
            }
            .onAppear {
                if !hasSeenDashboardOnboarding {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                        showDashboardOnboarding = true
                    }
                }
            }
            .onReceive(accumulationTimer) { _ in
                qadaVM.processAutoAccumulation(currentPrayers: prayerViewModel.prayers)
            }
            .sheet(isPresented: $showAboutSheet) {
                AboutHudaSheet()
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
        }
    }

    private var headerSection: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.greeting)
                    .font(Theme.Typography.largeTitle)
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
                        HudaIconView(style: .tinted, customColor: colorScheme == .dark ? .white : .black)
                            .frame(width: 22, height: 22)

                        Text("Huda")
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

    private var heroSection: some View {
        Button {
            selectedTab = .prayer
        } label: {
            Group {
                if let current = prayerViewModel.currentPrayer {
                    currentPrayerHero(current: current)
                } else if let next = prayerViewModel.nextPrayer {
                    liveHeroCard(next: next)
                } else if prayerViewModel.hasSelectedMosque && !prayerViewModel.prayers.isEmpty {
                    allDoneHero
                } else {
                    setupHero
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var quickActionsRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                QuickActionButton(
                    icon: "checkmark.seal.fill",
                    title: "Sunnah",
                    color: Theme.Colors.primary
                ) {
                    showAddSunnah = true
                }

                QuickActionButton(
                    icon: "book.fill",
                    title: "Quran",
                    color: Theme.Colors.secondary
                ) {
                    selectedTab = .quran
                }

                QuickActionButton(
                    icon: "clock.arrow.circlepath",
                    title: "Qada",
                    color: Theme.Colors.accentWarm
                ) {
                    navigateToQada = true
                }

                QuickActionButton(
                    icon: "moon.stars.fill",
                    title: "Fasting",
                    color: Theme.Colors.secondary
                ) {
                    navigateToFasting = true
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
        }
    }

    private var bentoSection: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Stats")
                    .font(Theme.Typography.title2)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        isBentoEditing.toggle()
                    }
                } label: {
                    Text(isBentoEditing ? "Done" : "Edit")
                        .font(Theme.Typography.callout)
                        .foregroundStyle(Theme.Colors.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Theme.Colors.primary.opacity(0.1))
                        .clipShape(Capsule())
                }
            }

            if isBentoEditing {
                bentoEditList
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            LazyVGrid(columns: columns, spacing: 12) {
                if viewModel.isBentoVisible(.khatam) {
                    BentoCard(
                        icon: "book.fill",
                        iconColor: Theme.Colors.primary,
                        title: "Khatam",
                        value: khatamValue,
                        subtitle: khatamSubtitle,
                        progress: KhatamViewModel.shared.activePlan?.progress
                    ) {
                        QuranView()
                    }
                }

                if viewModel.isBentoVisible(.asmaAlHusna) {
                    BentoCard(
                        icon: "list.star",
                        iconColor: Theme.Colors.accentWarm,
                        title: "99 Names",
                        value: "\(asmaVM.memorizedCount)/99",
                        subtitle: "Memorized",
                        progress: asmaVM.memorizationProgress
                    ) {
                        AsmaView()
                    }
                }

                if viewModel.isBentoVisible(.fasting) {
                    BentoCard(
                        icon: "moon.stars.fill",
                        iconColor: Theme.Colors.secondary,
                        title: "Fasting",
                        value: fastingBentoValue,
                        subtitle: fastingBentoSubtitle,
                        progress: fastingVM.progress
                    ) {
                        FastingTrackerView()
                    }
                }

                if viewModel.isBentoVisible(.sunnah) {
                    BentoCard(
                        icon: "checkmark.seal.fill",
                        iconColor: Theme.Colors.primary,
                        title: "Sunnah",
                        value: sunnahBentoValue,
                        subtitle: "Done today",
                        progress: sunnahProgress
                    ) {
                        SunnahTrackerView()
                    }
                }
            }
        }
    }

    private var bentoEditList: some View {
        VStack(spacing: 8) {
            ForEach(DashboardViewModel.BentoCard.allCases, id: \.self) { card in
                HStack(spacing: 12) {
                    Image(systemName: card.icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(card.color)
                        .frame(width: 30, height: 30)
                        .background(
                            Circle()
                                .fill(card.color.opacity(0.12))
                        )

                    Text(card.title)
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Spacer()

                    Toggle("", isOn: Binding(
                        get: { viewModel.isBentoVisible(card) },
                        set: { _ in
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                viewModel.toggleBento(card)
                            }
                        }
                    ))
                    .labelsHidden()
                    .tint(Theme.Colors.primary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
            }
        }
        .glassCard(radius: Theme.Radius.lg, padding: 0)
    }

    private var khatamValue: String {
        if let plan = KhatamViewModel.shared.activePlan {
            return "\(plan.percentComplete)%"
        }
        return "—"
    }

    private var khatamSubtitle: String {
        if let plan = KhatamViewModel.shared.activePlan {
            return "\(plan.daysRemaining)d remaining"
        }
        return "No active plan"
    }

    private var fastingBentoValue: String {
        if fastingVM.isRamadan {
            return "Day \(fastingVM.ramadanDayNumber ?? 1)"
        }
        if fastingVM.daysRemaining > 0 {
            return "\(fastingVM.daysRemaining)"
        }
        return "✓"
    }

    private var sunnahBentoValue: String {
        guard let vm = sunnahVM else { return "—" }
        return "\(vm.completedCount)/\(vm.totalCount)"
    }

    private var sunnahProgress: Double? {
        guard let vm = sunnahVM, vm.totalCount > 0 else { return nil }
        return Double(vm.completedCount) / Double(vm.totalCount)
    }

    private var fastingBentoSubtitle: String {
        if fastingVM.isRamadan {
            return "of Ramadan"
        }
        if fastingVM.daysRemaining > 0 {
            return "days to catch up"
        }
        return "All caught up"
    }

    private func currentPrayerHero(current: PrayerEntry) -> some View {
        VStack(spacing: Theme.Spacing.md) {
            HStack(alignment: .center) {
                HStack(spacing: 8) {
                    Image(systemName: current.name.icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.Colors.accentWarm)
                    Text(current.name.rawValue)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white)
                }

                Spacer()

                HStack(spacing: 6) {
                    Circle()
                        .fill(Theme.Colors.accentWarm)
                        .frame(width: 8, height: 8)
                        .overlay(
                            Circle()
                                .fill(Theme.Colors.accentWarm.opacity(0.4))
                                .frame(width: 16, height: 16)
                        )

                    Text("Now")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.accentWarm)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(Theme.Colors.accentWarm.opacity(0.2))
                .clipShape(Capsule())
            }

            Text(current.formattedTime)
                .font(.system(size: 42, weight: .bold, design: .serif))
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 6) {
                if let iqama = current.formattedIqamaTime {
                    Text("Iqama \(iqama)")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.accentWarm.opacity(0.9))

                    Text("·")
                        .foregroundStyle(Color.white.opacity(0.4))
                }

                Text(prayerViewModel.displayMosqueName)
                    .font(Theme.Typography.callout)
                    .foregroundStyle(Color.white.opacity(0.7))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let event = todayEvent {
                eventPill(event)
            }
        }
        .padding(Theme.Spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                LinearGradient(
                    colors: current.name.gradientColors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Circle()
                    .fill(Theme.Colors.accentWarm)
                    .frame(width: 180, height: 180)
                    .blur(radius: 50)
                    .offset(x: 100, y: 50)
                    .opacity(0.3)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous))
        .shadow(color: Theme.Colors.accentWarm.opacity(0.3), radius: 25, x: 0, y: 15)
    }

    private func liveHeroCard(next: PrayerEntry) -> some View {
        VStack(spacing: Theme.Spacing.md) {
            HStack(alignment: .center) {
                HStack(spacing: 8) {
                    Image(systemName: next.name.icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.9))
                    Text(next.name.rawValue)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white)
                }

                Spacer()

                VStack(spacing: 3) {
                    Text(prayerViewModel.formattedCountdown)
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(Theme.Colors.surface)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Theme.Colors.secondary.opacity(0.3))
                        .clipShape(Capsule())
                        .contentTransition(.numericText())
                        .animation(.linear(duration: 0.3), value: prayerViewModel.formattedCountdown)

                    if let iqama = next.formattedIqamaTime {
                        Text("Iqama \(iqama)")
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.5))
                    }
                }
            }

            Text(next.formattedTime)
                .font(.system(size: 42, weight: .bold, design: .serif))
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity, alignment: .leading)

            Text(prayerViewModel.displayMosqueName)
                .font(Theme.Typography.callout)
                .foregroundStyle(Color.white.opacity(0.7))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)

            if let event = todayEvent {
                eventPill(event)
            }
        }
        .padding(Theme.Spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                LinearGradient(
                    colors: next.name.gradientColors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Circle()
                    .fill(Theme.Colors.accent)
                    .frame(width: 150, height: 150)
                    .blur(radius: 40)
                    .offset(x: 100, y: 50)
                    .opacity(0.4)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous))
        .shadow(color: Theme.Colors.primary.opacity(0.4), radius: 25, x: 0, y: 15)
    }

    private var allDoneHero: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Theme.Colors.secondary)
                Text("All Prayers Done")
                    .font(Theme.Typography.subheadline.weight(.medium))
                    .foregroundStyle(Color.white.opacity(0.9))
                Spacer()
            }

            Text("Masha'Allah")
                .font(.system(size: 34, weight: .bold, design: .serif))
                .foregroundStyle(Color.white)

            Text("See you tomorrow, in sha Allah")
                .font(Theme.Typography.callout)
                .foregroundStyle(Color.white.opacity(0.7))
        }
        .padding(Theme.Spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                Theme.Colors.primaryDark
                LinearGradient(
                    colors: [Theme.Colors.primary.opacity(0.8), Theme.Colors.primaryDark.opacity(0.2)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous))
        .shadow(color: Theme.Colors.primary.opacity(0.4), radius: 25, x: 0, y: 15)
    }

    private var setupHero: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            HStack {
                Image(systemName: "moon.stars.fill")
                    .foregroundStyle(Theme.Colors.secondary)
                Text("Prayer Times")
                    .font(Theme.Typography.subheadline.weight(.medium))
                    .foregroundStyle(Color.white.opacity(0.9))
                Spacer()
            }

            Text("Connect a Mosque")
                .font(.system(size: 28, weight: .bold, design: .serif))
                .foregroundStyle(Color.white)

            Text("Tap here to set up your mosque and see live prayer times")
                .font(Theme.Typography.callout)
                .foregroundStyle(Color.white.opacity(0.7))
        }
        .padding(Theme.Spacing.lg)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                Theme.Colors.primaryDark
                LinearGradient(
                    colors: [Theme.Colors.primary.opacity(0.8), Theme.Colors.primaryDark.opacity(0.2)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Circle()
                    .fill(Theme.Colors.accent)
                    .frame(width: 150, height: 150)
                    .blur(radius: 40)
                    .offset(x: 100, y: 50)
                    .opacity(0.6)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous))
        .shadow(color: Theme.Colors.primary.opacity(0.4), radius: 25, x: 0, y: 15)
    }

    private func eventPill(_ name: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "star.fill")
                .font(.system(size: 9))
                .foregroundStyle(Theme.Colors.accentWarm)

            Text(name)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Color.white.opacity(0.15))
        .clipShape(Capsule())
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func loadTodayEvent() async {
        let hijri = Calendar(identifier: .islamicCivil)
        let month = hijri.component(.month, from: Date())
        let day = hijri.component(.day, from: Date())
        let events = await IslamicCalendarService.shared.fetchSpecialDays()
        await MainActor.run {
            todayEvent = events.first { $0.month == month && $0.day == day }?.name
        }
    }

    private var featuresGrid: some View {
        LazyVGrid(columns: columns, spacing: Theme.Spacing.md) {
            ForEach(viewModel.features) { feature in
                if isEditing {
                    FeatureCard(
                        title: feature.title,
                        subtitle: feature.subtitle,
                        icon: feature.icon,
                        isSystemIcon: feature.isSystemIcon,
                        color: feature.color
                    )
                    .rotationEffect(.degrees(isEditing ? Double.random(in: -1.2...1.2) : 0))
                    .animation(
                        isEditing ? .easeInOut(duration: 0.12).repeatForever(autoreverses: true) : .default,
                        value: isEditing
                    )
                    .onDrag {
                        self.draggedItem = feature
                        return NSItemProvider(object: feature.id.uuidString as NSString)
                    }
                    .onDrop(of: [.text], delegate: DashboardDropDelegate(item: feature, items: $viewModel.features, draggedItem: $draggedItem))
                } else if feature.isComingSoon {
                    NavigationLink(value: feature.destination) {
                        FeatureCard(
                            title: feature.title,
                            subtitle: feature.subtitle,
                            icon: feature.icon,
                            isSystemIcon: feature.isSystemIcon,
                            color: feature.color
                        )
                        .overlay(alignment: .topTrailing) {
                            Text("Soon")
                                .font(.system(size: 8, weight: .heavy, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(
                                    Capsule()
                                        .fill(Theme.Colors.accentWarm.gradient)
                                )
                                .offset(x: -8, y: 8)
                        }
                    }
                    .buttonStyle(.plain)
                } else if let tab = tab(for: feature.destination) {
                    Button {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                            selectedTab = tab
                        }
                    } label: {
                        FeatureCard(
                            title: feature.title,
                            subtitle: feature.subtitle,
                            icon: feature.icon,
                            isSystemIcon: feature.isSystemIcon,
                            color: feature.color
                        )
                    }
                    .buttonStyle(.plain)
                } else {
                    NavigationLink(value: feature.destination) {
                        FeatureCard(
                            title: feature.title,
                            subtitle: feature.subtitle,
                            icon: feature.icon,
                            isSystemIcon: feature.isSystemIcon,
                            color: feature.color
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .navigationDestination(for: DashboardViewModel.Destination.self) { destination in
            destinationView(for: destination)
        }
    }

    private func tab(for destination: DashboardViewModel.Destination) -> Tab? {
        switch destination {
        case .prayerTimes: return .prayer
        case .qibla: return .qibla
        case .quran: return .quran
        case .finance: return .finance
        case .fastingTracker: return nil
        case .hijriCalendar: return nil
        case .asmaAlHusna: return nil
        default: return nil
        }
    }

    private var qadaWidget: some View {
        NavigationLink(value: DashboardViewModel.Destination.missedPrayers) {
            HStack(spacing: Theme.Spacing.md) {
                ZStack {
                    Circle()
                        .stroke(Theme.Colors.surfaceSecondary.opacity(0.5), lineWidth: 4)
                        .frame(width: 40, height: 40)

                    Circle()
                        .trim(from: 0, to: min(max(qadaVM.globalProgress, 0), 1))
                        .stroke(
                            LinearGradient(
                                colors: [Theme.Colors.accentWarm, Theme.Colors.secondary],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 4, lineCap: .round)
                        )
                        .frame(width: 40, height: 40)
                        .rotationEffect(.degrees(-90))

                    Text("\(Int(min(max(qadaVM.globalProgress, 0), 1) * 100))")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textPrimary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Qada Tracker")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Text("\(qadaVM.data.totalRemaining) \(qadaVM.data.totalRemaining == 1 ? "prayer" : "prayers") remaining")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }

                Spacer()

                HStack(spacing: 10) {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(qadaVM.isAutoAccumulationActive ? Theme.Colors.success : Theme.Colors.textTertiary.opacity(0.3))
                            .frame(width: 6, height: 6)
                        Text(qadaVM.isAutoAccumulationActive ? "Auto" : "Manual")
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .foregroundStyle(qadaVM.isAutoAccumulationActive ? Theme.Colors.success : Theme.Colors.textTertiary)
                    }

                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, 12)
            .glassCard(radius: Theme.Radius.lg, padding: 0)
        }
        .buttonStyle(.plain)
    }

    private var fastingWidget: some View {
        NavigationLink(value: DashboardViewModel.Destination.fastingTracker) {
            HStack(spacing: Theme.Spacing.md) {
                ZStack {
                    Circle()
                        .stroke(Theme.Colors.surfaceSecondary.opacity(0.5), lineWidth: 4)
                        .frame(width: 40, height: 40)

                    Circle()
                        .trim(from: 0, to: min(max(fastingVM.progress, 0), 1))
                        .stroke(
                            LinearGradient(
                                colors: [Theme.Colors.secondary, Theme.Colors.accentWarm],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 4, lineCap: .round)
                        )
                        .frame(width: 40, height: 40)
                        .rotationEffect(.degrees(-90))

                    Image(systemName: fastingVM.isRamadan ? "moon.stars.fill" : "moon.stars")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.Colors.secondary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(fastingVM.isRamadan ? "Ramadan" : "Fasting Tracker")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Text(fastingVM.daysRemaining > 0
                         ? "\(fastingVM.daysRemaining) day\(fastingVM.daysRemaining > 1 ? "s" : "") to catch up"
                         : (fastingVM.isRamadan ? "Day \(fastingVM.ramadanDayNumber ?? 1) of 30" : "All caught up!"))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(fastingVM.daysRemaining > 0 ? Theme.Colors.textTertiary : Theme.Colors.success)
                }

                Spacer()

                if fastingVM.isRamadan {
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            fastingVM.addMissedDay()
                        }
                    } label: {
                        Text("Missed")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [Theme.Colors.accentWarm, Theme.Colors.accentWarm.opacity(0.8)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                } else if fastingVM.daysRemaining > 0 {
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            fastingVM.catchUpDay()
                        }
                    } label: {
                        Text("Caught up")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [Theme.Colors.secondary, Theme.Colors.success],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, 12)
            .glassCard(radius: Theme.Radius.lg, padding: 0)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func destinationView(for destination: DashboardViewModel.Destination) -> some View {
        switch destination {
        case .prayerTimes:
            PrayerTimesView()
        case .qibla:
            QiblaView()
        case .duaAssistant:
            DuaAssistantView()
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
        }
    }
}

struct DashboardDropDelegate: DropDelegate {
    let item: DashboardViewModel.Feature
    @Binding var items: [DashboardViewModel.Feature]
    @Binding var draggedItem: DashboardViewModel.Feature?

    func dropEntered(info: DropInfo) {
        guard let draggedItem = self.draggedItem,
              draggedItem.id != item.id,
              let fromIndex = items.firstIndex(where: { $0.id == draggedItem.id }),
              let toIndex = items.firstIndex(where: { $0.id == item.id })
        else { return }

        withAnimation(.default) {
            items.move(fromOffsets: IndexSet(integer: fromIndex), toOffset: toIndex > fromIndex ? toIndex + 1 : toIndex)
        }
    }

    func performDrop(info: DropInfo) -> Bool {
        self.draggedItem = nil
        return true
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        return DropProposal(operation: .move)
    }
}

#Preview {
    DashboardView(selectedTab: .constant(.home))
        .environment(PrayerTimesViewModel())
}
