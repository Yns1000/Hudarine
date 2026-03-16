import SwiftUI

struct PrayerTimesView: View {
    @Environment(PrayerTimesViewModel.self) private var viewModel
    @State private var showSearch = false
    @State private var showOnboarding = false
    @State private var showNotificationSettings = false
    @State private var showPrayerSettings = false
    @AppStorage("hasSeenPrayerTimesOnboarding") private var hasSeenPrayerTimesOnboarding = false

    var body: some View {
        @Bindable var viewModel = viewModel

        Group {
            if viewModel.savedMosques.isEmpty {
                emptyState
            } else {
                mosqueTabView(binding: $viewModel)
            }
        }
        .background(
            Theme.Colors.background
            .ignoresSafeArea()
        )
        .navigationTitle("Prayer")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    showPrayerSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.Colors.primary)
                        .frame(width: 34, height: 34)
                        .background(Theme.Colors.primary.opacity(0.1))
                        .clipShape(Circle())
                }
            }

            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 8) {
                    Button {
                        showNotificationSettings = true
                    } label: {
                        Image(systemName: "bell.badge.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.Colors.accentWarm)
                            .frame(width: 34, height: 34)
                            .background(Theme.Colors.accentWarm.opacity(0.1))
                            .clipShape(Circle())
                    }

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

                    Button {
                        showSearch = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(Theme.Colors.primary)
                    }
                }
            }
        }
        .sheet(isPresented: $showSearch, onDismiss: {
            if viewModel.hasSelectedMosque && viewModel.prayers.isEmpty && !viewModel.isLoading {
                viewModel.loadPrayerTimes()
            }
        }) {
            MosqueSearchView(viewModel: viewModel)
        }
        .sheet(isPresented: $showOnboarding) {
            PrayerTimesOnboardingView()
        }
        .sheet(isPresented: $showNotificationSettings) {
            PrayerNotificationSheet()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showPrayerSettings) {
            PrayerSettingsSheet()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .onAppear {
            if viewModel.hasSelectedMosque && viewModel.prayers.isEmpty {
                viewModel.loadPrayerTimes()
            }
            if !hasSeenPrayerTimesOnboarding {
                showOnboarding = true
                hasSeenPrayerTimesOnboarding = true
            }
        }
    }

    private func mosqueTabView(binding: Bindable<PrayerTimesViewModel>) -> some View {
        TabView(selection: binding.currentMosqueIndex) {
            ForEach(Array(viewModel.savedMosques.enumerated()), id: \.element.id) { index, mosque in
                mosquePage(for: mosque, at: index)
                    .tag(index)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .onChange(of: viewModel.currentMosqueIndex) { oldValue, newValue in
            guard oldValue != newValue else { return }
            viewModel.switchToMosque(at: newValue)
        }
        .overlay(alignment: .topLeading) {
            if viewModel.savedMosques.count > 1 {
                pageIndicator
                    .padding(.top, -44)
                    .padding(.leading, Theme.Spacing.md)
            }
        }
    }

    private var pageIndicator: some View {
        HStack(spacing: 6) {
            ForEach(0..<viewModel.savedMosques.count, id: \.self) { index in
                Circle()
                    .fill(index == viewModel.currentMosqueIndex
                          ? Theme.Colors.primary
                          : Theme.Colors.textTertiary.opacity(0.3))
                    .frame(
                        width: index == viewModel.currentMosqueIndex ? 8 : 6,
                        height: index == viewModel.currentMosqueIndex ? 8 : 6
                    )
                    .animation(.easeInOut(duration: 0.2), value: viewModel.currentMosqueIndex)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
                .overlay(
                    Capsule()
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Theme.Colors.glassBorderBright,
                                    Theme.Colors.glassBorderFaint,
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 0.5
                        )
                )
        )
    }

    private func mosquePage(for mosque: SavedMosque, at index: Int) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Spacing.lg) {
                if index == viewModel.currentMosqueIndex {
                    activePageContent(for: mosque, at: index)
                } else {
                    cachedPageContent(for: mosque, at: index)
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.top, 0)
            .padding(.bottom, 110)
        }
    }

    private func activePageContent(for mosque: SavedMosque, at index: Int) -> some View {
        Group {
            if viewModel.isLoading && viewModel.prayers.isEmpty {
                loadingState
            } else if let error = viewModel.errorMessage, viewModel.prayers.isEmpty {
                mosqueHeader(for: mosque, at: index)
                errorState(message: error)
            } else {
                mosqueHeader(for: mosque, at: index)
                heroCard
                eidPrayerBanner
                prayerList
                mawaqitCredit
            }
        }
    }

    private func cachedPageContent(for mosque: SavedMosque, at index: Int) -> some View {
        let cached = viewModel.prayersCache[mosque.slug] ?? []
        return Group {
            mosqueHeader(for: mosque, at: index)
            if cached.isEmpty {
                VStack(spacing: Theme.Spacing.md) {
                    Spacer().frame(height: 60)
                    ProgressView()
                        .controlSize(.large)
                        .tint(Theme.Colors.primary)
                    Text("Swipe to load…")
                        .font(Theme.Typography.callout)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
            } else {
                staticHeroCard(prayers: cached)
                staticPrayerList(prayers: cached)
                mawaqitCredit
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()

            VStack(spacing: Theme.Spacing.md) {
                ZStack {
                    Circle()
                        .fill(Theme.Colors.primary.opacity(0.08))
                        .frame(width: 120, height: 120)

                    Image(systemName: "building.columns.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Theme.Colors.primary, Theme.Colors.primaryLight],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }

                Text("Connect to a Mosque")
                    .font(Theme.Typography.title)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("Search for a mosque near you to see accurate prayer times powered by Mawaqit.")
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Theme.Spacing.lg)
            }

            Button {
                showSearch = true
            } label: {
                HStack(spacing: Theme.Spacing.sm) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 16, weight: .semibold))
                    Text("Find a Mosque")
                        .font(Theme.Typography.headline)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .fill(Theme.Colors.primary)
                )
                .shadow(color: Theme.Colors.primary.opacity(0.3), radius: 12, x: 0, y: 6)
            }
            .padding(.horizontal, Theme.Spacing.xl)

            HStack(spacing: Theme.Spacing.xs) {
                Text("Powered by")
                    .font(Theme.Typography.caption2)
                    .foregroundStyle(Theme.Colors.textTertiary)
                Text("Mawaqit")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.primary)
            }

            Spacer()
            Spacer()
        }
    }

    private var loadingState: some View {
        VStack(spacing: Theme.Spacing.lg) {
            Spacer().frame(height: 80)
            ProgressView()
                .controlSize(.large)
                .tint(Theme.Colors.primary)
            Text("Loading prayer times…")
                .font(Theme.Typography.callout)
                .foregroundStyle(Theme.Colors.textSecondary)
        }
    }

    private func errorState(message: String) -> some View {
        VStack(spacing: Theme.Spacing.md) {
            Spacer().frame(height: 40)
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 44))
                .foregroundStyle(Theme.Colors.warning)

            Text("Could not load prayer times")
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.textPrimary)

            Text(message)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textTertiary)

            Button("Retry") { viewModel.loadPrayerTimes() }
                .font(Theme.Typography.headline)
                .foregroundStyle(.white)
                .padding(.horizontal, Theme.Spacing.xl)
                .padding(.vertical, 12)
                .background(Theme.Colors.primary)
                .clipShape(Capsule())
                .padding(.top, Theme.Spacing.sm)
        }
    }

    private func mosqueHeader(for mosque: SavedMosque, at index: Int) -> some View {
        let apiName = index == viewModel.currentMosqueIndex
            ? viewModel.mosqueName
            : viewModel.mosqueNamesCache[mosque.slug] ?? mosque.name
        let displayAddress = index == viewModel.currentMosqueIndex
            ? viewModel.mosqueAddress
            : viewModel.mosqueAddressesCache[mosque.slug] ?? mosque.localisation ?? ""

        let isArabic = viewModel.nameIsArabic(apiName) || viewModel.nameIsArabic(mosque.name)
        let primaryName = isArabic ? viewModel.translateArabicName(apiName) : apiName
        let arabicSubtitle: String? = isArabic ? apiName : nil

        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: Theme.Spacing.sm) {
                Image("mosque-02")
                    .renderingMode(.template)
                    .resizable()
                    .interpolation(.high)
                    .antialiased(true)
                    .scaledToFit()
                    .frame(width: 16, height: 16)
                    .foregroundStyle(Theme.Colors.primary)

                Text(primaryName)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .lineLimit(1)

                Spacer()

                Menu {
                    Button(role: .destructive) {
                        viewModel.removeMosque(at: index)
                    } label: {
                        Label("Remove Mosque", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .frame(width: 30, height: 30)
                        .contentShape(Circle())
                }
            }

            HStack {
                if let arabic = arabicSubtitle {
                    Text(arabic)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .lineLimit(1)
                } else if !displayAddress.isEmpty {
                    Text(displayAddress)
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .lineLimit(1)
                }

                Spacer()

                Text(Date.now, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated))
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
            .padding(.leading, 25)

            if arabicSubtitle != nil && !displayAddress.isEmpty {
                Text(displayAddress)
                    .font(Theme.Typography.caption)
                    .foregroundStyle(Theme.Colors.textTertiary)
                    .lineLimit(1)
                    .padding(.leading, 25)
            }
        }
    }

    private var heroCard: some View {
        Group {
            if let next = viewModel.nextPrayer {
                VStack(spacing: Theme.Spacing.md) {
                    Text("NEXT PRAYER")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .tracking(2)
                        .foregroundStyle(.white.opacity(0.7))

                    HStack(spacing: Theme.Spacing.md) {
                        Image(systemName: next.name.icon)
                            .font(.system(size: 28))
                            .foregroundStyle(.white)

                        Text(next.name.rawValue)
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }

                    HStack(spacing: 6) {
                        Text(next.formattedTime)
                            .font(.system(size: 18, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.8))

                        if let iqama = next.formattedIqamaTime {
                            Text("•")
                                .foregroundStyle(.white.opacity(0.4))
                            Text("Iqama \(iqama)")
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.6))
                        }
                    }

                    HStack(spacing: Theme.Spacing.xs) {
                        Image(systemName: "timer")
                            .font(.system(size: 14))
                        Text(viewModel.formattedCountdown)
                            .font(.system(size: 22, weight: .bold, design: .monospaced))
                            .contentTransition(.numericText())
                            .animation(.linear(duration: 0.3), value: viewModel.formattedCountdown)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(.white.opacity(0.15))
                    .clipShape(Capsule())
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, Theme.Spacing.xl)
                .padding(.horizontal, Theme.Spacing.lg)
                .background(heroBackground(for: next.name))
            }
        }
    }

    private func staticHeroCard(prayers: [PrayerEntry]) -> some View {
        let now = Date()
        let nextSalat = prayers.first(where: { $0.time > now && $0.name.isSalat })

        return Group {
            if let next = nextSalat {
                VStack(spacing: Theme.Spacing.md) {
                    Text("NEXT PRAYER")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .tracking(2)
                        .foregroundStyle(.white.opacity(0.7))

                    HStack(spacing: Theme.Spacing.md) {
                        Image(systemName: next.name.icon)
                            .font(.system(size: 28))
                            .foregroundStyle(.white)

                        Text(next.name.rawValue)
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }

                    HStack(spacing: 6) {
                        Text(next.formattedTime)
                            .font(.system(size: 18, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.8))

                        if let iqama = next.formattedIqamaTime {
                            Text("•")
                                .foregroundStyle(.white.opacity(0.4))
                            Text("Iqama \(iqama)")
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.6))
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, Theme.Spacing.xl)
                .padding(.horizontal, Theme.Spacing.lg)
                .background(heroBackground(for: next.name))
            }
        }
    }

    private func heroBackground(for prayer: PrayerName) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: prayer.gradientColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            RoundedRectangle(cornerRadius: Theme.Radius.xl, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.3), .white.opacity(0.0)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.5
                )
        }
        .shadow(
            color: Theme.Colors.primary.opacity(0.3),
            radius: 20, x: 0, y: 10
        )
    }

    private var prayerList: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            scheduleHeader(title: viewModel.isShowingTomorrowSchedule ? "Tomorrow's Schedule" : "Today's Schedule")
            ForEach(viewModel.prayers) { prayer in
                prayerRow(prayer, isLive: true)
            }
        }
    }

    private func staticPrayerList(prayers: [PrayerEntry]) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            scheduleHeader(title: "Today's Schedule")
            ForEach(prayers) { prayer in
                prayerRow(prayer, isLive: false)
            }
        }
    }

    private func scheduleHeader(title: String) -> some View {
        HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "clock.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.Colors.primary)

            Text(title)
                .font(Theme.Typography.callout)
                .foregroundStyle(Theme.Colors.textSecondary)

            Rectangle()
                .fill(Theme.Colors.divider)
                .frame(height: 0.5)
        }
    }

    private func prayerRow(_ prayer: PrayerEntry, isLive: Bool) -> some View {
        prayerRowContent(prayer, isLive: isLive)
    }

    private func prayerRowContent(_ prayer: PrayerEntry, isLive: Bool) -> some View {
        let isHighlighted = prayer.isNext || prayer.isCurrent
        let highlightColor = prayer.isCurrent ? Theme.Colors.accentWarm : Theme.Colors.primary

        return HStack(spacing: Theme.Spacing.md) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        isHighlighted
                            ? highlightColor.opacity(0.15)
                            : prayer.name == .imsak || prayer.name == .jumua
                                ? badgeColor(for: prayer.name).opacity(0.1)
                                : Theme.Colors.surfaceSecondary
                    )
                    .frame(width: 44, height: 44)

                Image(systemName: prayer.name.icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(
                        isHighlighted
                            ? highlightColor
                            : prayer.name == .imsak || prayer.name == .jumua
                                ? badgeColor(for: prayer.name)
                                : prayer.isPassed
                                    ? Theme.Colors.textTertiary
                                    : Theme.Colors.textSecondary
                    )
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(prayer.name.rawValue)
                    .font(.system(size: 16, weight: isHighlighted ? .bold : .semibold, design: .rounded))
                    .foregroundStyle(
                        isHighlighted
                            ? Theme.Colors.textPrimary
                            : prayer.isPassed
                                ? Theme.Colors.textTertiary
                                : Theme.Colors.textPrimary
                    )

                if prayer.isCurrent {
                    Text("It's time!")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.accentWarm)
                } else if prayer.name == .imsak {
                    Text("End of Suhoor")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }

            Spacer()

            if prayer.isCurrent {
                HStack(spacing: 4) {
                    Circle()
                        .fill(Theme.Colors.accentWarm)
                        .frame(width: 6, height: 6)
                    Text("Now")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.accentWarm)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Theme.Colors.accentWarm.opacity(0.15))
                .clipShape(Capsule())
            } else if prayer.isNext {
                Image(systemName: "arrow.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Theme.Colors.primary)
                    .frame(width: 24, height: 24)
                    .background(Theme.Colors.primary.opacity(0.1))
                    .clipShape(Circle())
            }

            VStack(alignment: .trailing, spacing: 2) {
                Text(prayer.formattedTime)
                    .font(.system(size: 17, weight: isHighlighted ? .bold : .medium, design: .rounded))
                    .foregroundStyle(
                        prayer.isCurrent
                            ? Theme.Colors.accentWarm
                            : prayer.isNext
                                ? Theme.Colors.primary
                                : prayer.name == .jumua
                                    ? Theme.Colors.secondary
                                    : prayer.isPassed
                                        ? Theme.Colors.textTertiary
                                        : Theme.Colors.textPrimary
                    )

                if let iqama = prayer.formattedIqamaTime {
                    Text("Iqama \(iqama)")
                        .font(.system(size: 11, weight: prayer.isCurrent ? .semibold : .medium, design: .rounded))
                        .foregroundStyle(prayer.isCurrent ? Theme.Colors.accentWarm.opacity(0.7) : Theme.Colors.textTertiary)
                }
            }

            if prayer.isPassed && !prayer.isCurrent && prayer.name.isSalat {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.Colors.primary.opacity(0.5))
            }

            if prayer.name.isSalat && isLive {
                Button {
                    viewModel.toggleNotification(for: prayer.name)
                } label: {
                    Image(systemName: viewModel.isNotificationEnabled(for: prayer.name) ? "bell.fill" : "bell.slash")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(
                            viewModel.isNotificationEnabled(for: prayer.name)
                                ? Theme.Colors.accentWarm
                                : Theme.Colors.textTertiary
                        )
                        .frame(width: 32, height: 32)
                        .background(
                            viewModel.isNotificationEnabled(for: prayer.name)
                                ? Theme.Colors.accentWarm.opacity(0.1)
                                : Theme.Colors.surfaceSecondary
                        )
                        .clipShape(Circle())
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 14)
        .background {
            if prayer.isCurrent {
                ZStack {
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .fill(.ultraThinMaterial)

                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Theme.Colors.accentWarm.opacity(0.4), Theme.Colors.accentWarm.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                }
            } else if prayer.isNext {
                ZStack {
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .fill(.ultraThinMaterial)

                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Theme.Colors.primary.opacity(0.3), Theme.Colors.primary.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                }
            } else {
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Theme.Colors.glassBorderBright,
                                        Theme.Colors.glassBorderFaint,
                                        Theme.Colors.glassBorderMid,
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.5
                            )
                    )
            }
        }
    }

    @ViewBuilder
    private var eidPrayerBanner: some View {
        if viewModel.aidPrayerTime != nil || viewModel.aidPrayerTime2 != nil {
            VStack(spacing: Theme.Spacing.sm) {
                HStack(spacing: Theme.Spacing.sm) {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(Theme.Colors.accentWarm)

                    Text("Eid Prayer")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Spacer()

                    Image(systemName: "sparkles")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.Colors.accentWarm.opacity(0.6))
                }

                if let time1 = viewModel.aidPrayerTime {
                    HStack(spacing: Theme.Spacing.sm) {
                        Text("1st Prayer")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.Colors.textSecondary)
                        Spacer()
                        Text(time1)
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.Colors.accentWarm)
                    }
                }

                if let time2 = viewModel.aidPrayerTime2 {
                    HStack(spacing: Theme.Spacing.sm) {
                        Text("2nd Prayer")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(Theme.Colors.textSecondary)
                        Spacer()
                        Text(time2)
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.Colors.accentWarm)
                    }
                }
            }
            .padding(Theme.Spacing.md)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Theme.Colors.accentWarm.opacity(0.12), Theme.Colors.secondary.opacity(0.08)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )

                    RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Theme.Colors.accentWarm.opacity(0.4), Theme.Colors.accentWarm.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                }
            )
        }
    }

    private var mawaqitCredit: some View {
        HStack(spacing: 4) {
            Image(systemName: "heart.fill")
                .font(.system(size: 8))
                .foregroundStyle(Theme.Colors.textTertiary.opacity(0.5))

            Text("Prayer times powered by")
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.Colors.textTertiary.opacity(0.5))

            Link("Mawaqit", destination: URL(string: "https://mawaqit.net")!)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.Colors.primary.opacity(0.6))
        }
        .padding(.top, Theme.Spacing.sm)
    }

    private func badgeColor(for prayer: PrayerName) -> Color {
        switch prayer {
        case .imsak: return Theme.Colors.accentWarm
        case .jumua: return Theme.Colors.secondary
        default: return Theme.Colors.textSecondary
        }
    }
}

#Preview {
    NavigationStack {
        PrayerTimesView()
    }
    .environment(PrayerTimesViewModel())
}
