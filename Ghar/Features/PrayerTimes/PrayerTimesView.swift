import SwiftUI

struct PrayerTimesView: View {
    @Environment(PrayerTimesViewModel.self) private var viewModel
    @State private var showSearch = false
    @State private var showOnboarding = false
    @State private var showNotificationSettings = false
    @State private var showPrayerSettings = false
    @State private var mosqueInfoTarget: MosqueInfoTarget?
    @State private var showDirectionsOptions = false
    @State private var showSalatGuide = false
    @State private var prayerHowTo: PrayerHowToItem?
    @Environment(\.openURL) private var openURL

    private struct MosqueInfoTarget: Identifiable {
        let name: String
        let localisation: String?
        let facilities: MosqueFacilities?
        let latitude: Double?
        let longitude: Double?
        var id: String { name }
    }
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
        .navigationTitle(String(localized: "Prayer", bundle: LanguageManager.bundle))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    showPrayerSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.Colors.primary)
                }
            }

            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    showNotificationSettings = true
                } label: {
                    Image(systemName: "bell.badge.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.Colors.accentWarm)
                }

                Button {
                    showOnboarding = true
                } label: {
                    Image(systemName: "info.circle")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.Colors.primary)
                }

                Button {
                    showSearch = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.Colors.primary)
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
        .sheet(item: $mosqueInfoTarget) { target in
            MosqueInfoSheet(
                mosqueName: target.name,
                localisation: target.localisation,
                facilities: target.facilities,
                latitude: target.latitude,
                longitude: target.longitude
            )
        }
        .onAppear {
            if viewModel.hasSelectedMosque && viewModel.prayers.isEmpty {
                viewModel.loadPrayerTimes()
            }
            if !hasSeenPrayerTimesOnboarding {
                showOnboarding = true
                hasSeenPrayerTimesOnboarding = true
            }
            viewModel.checkMosqueProximity()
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
                .fill(Color(UIColor.secondarySystemGroupedBackground))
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
        GeometryReader { geometry in
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Spacing.md) {
                    if viewModel.savedMosques.count > 1 {
                        pageIndicator
                            .frame(maxWidth: .infinity)
                    }

                    if index == viewModel.currentMosqueIndex {
                        activePageContent(for: mosque, at: index)
                    } else {
                        cachedPageContent(for: mosque, at: index)
                    }
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.top, 0)
                .padding(.bottom, 104)
                .frame(minHeight: geometry.size.height, alignment: .top)
            }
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

                if viewModel.proximityService.shouldShowBanner {
                    MosqueDistanceBanner(
                        distance: viewModel.proximityService.formattedDistance,
                        onChangeMosque: { showSearch = true },
                        onDismiss: {
                            withAnimation(.easeOut(duration: 0.25)) {
                                viewModel.proximityService.dismissBanner()
                            }
                        }
                    )
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                if let suggestedIndex = viewModel.suggestedMosqueIndex,
                   suggestedIndex < viewModel.savedMosques.count {
                    nearestMosqueSuggestion(for: viewModel.savedMosques[suggestedIndex])
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                eidPrayerBanner
                prayerList
                howToPrayCard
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
                    Text("Swipe to load…", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.callout)
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
            } else {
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

                    Image("mosque-02")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 48, height: 48)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Theme.Colors.primary, Theme.Colors.primaryLight],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }

                Text("Connect to a Mosque", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.title)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text("Search for a mosque near you to see accurate prayer times powered by Mawaqit.", bundle: LanguageManager.bundle)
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
                    Text("Find a Mosque", bundle: LanguageManager.bundle)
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
                Text(String(localized: "Powered by", bundle: LanguageManager.bundle))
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
        GharLoadingView(String(localized: "Loading prayer times…", bundle: LanguageManager.bundle))
    }

    private func errorState(message: String) -> some View {
        VStack(spacing: Theme.Spacing.md) {
            Spacer().frame(height: 40)
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 44))
                .foregroundStyle(Theme.Colors.warning)

            Text("Could not load prayer times", bundle: LanguageManager.bundle)
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.textPrimary)

            Text(message)
                .font(Theme.Typography.caption)
                .foregroundStyle(Theme.Colors.textTertiary)

            Button(String(localized: "Retry", bundle: LanguageManager.bundle)) { viewModel.loadPrayerTimes() }
                .font(Theme.Typography.headline)
                .foregroundStyle(.white)
                .padding(.horizontal, Theme.Spacing.xl)
                .padding(.vertical, 12)
                .background(Theme.Colors.primary)
                .clipShape(Capsule())
                .padding(.top, Theme.Spacing.sm)

            if let mosque = viewModel.currentMosque,
               let url = URL(string: "https://mawaqit.net/fr/\(mosque.slug)") {
                Link(destination: url) {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.up.right.square")
                            .font(.system(size: 13, weight: .semibold))
                        Text("View on Mawaqit", bundle: LanguageManager.bundle)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(Theme.Colors.primary)
                    .padding(.horizontal, Theme.Spacing.lg)
                    .padding(.vertical, 10)
                    .background(Theme.Colors.primary.opacity(0.1))
                    .clipShape(Capsule())
                }
            }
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
                Button {
                    mosqueInfoTarget = MosqueInfoTarget(
                        name: primaryName,
                        localisation: displayAddress.isEmpty ? nil : displayAddress,
                        facilities: PrayerCalendarStore.shared.load(slug: mosque.slug)?.facilities,
                        latitude: mosque.latitude,
                        longitude: mosque.longitude
                    )
                } label: {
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

                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Spacer()

                Menu {
                    Button {
                        mosqueInfoTarget = MosqueInfoTarget(
                            name: primaryName,
                            localisation: displayAddress.isEmpty ? nil : displayAddress,
                            facilities: PrayerCalendarStore.shared.load(slug: mosque.slug)?.facilities,
                            latitude: mosque.latitude,
                            longitude: mosque.longitude
                        )
                    } label: {
                        Label(String(localized: "Mosque info", bundle: LanguageManager.bundle), systemImage: "info.circle")
                    }

                    Button {
                        shareTimetable()
                    } label: {
                        Label(String(localized: "Share today's times", bundle: LanguageManager.bundle), systemImage: "square.and.arrow.up")
                    }

                    Button(role: .destructive) {
                        viewModel.removeMosque(at: index)
                    } label: {
                        Label(String(localized: "Remove Mosque", bundle: LanguageManager.bundle), systemImage: "trash")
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

    private var prayerList: some View {
        prayerTimeline(
            prayers: viewModel.prayers,
            isLive: true,
            title: viewModel.isShowingTomorrowSchedule
                ? String(localized: "Tomorrow's Schedule", bundle: LanguageManager.bundle)
                : String(localized: "Today's Schedule", bundle: LanguageManager.bundle)
        )
    }

    private func staticPrayerList(prayers: [PrayerEntry]) -> some View {
        prayerTimeline(
            prayers: prayers,
            isLive: false,
            title: String(localized: "Today's Schedule", bundle: LanguageManager.bundle)
        )
    }

    private func focusedPrayerId(in prayers: [PrayerEntry]) -> String? {
        if let current = prayers.first(where: { $0.isCurrent }) {
            return current.id
        }
        if let next = prayers.first(where: { $0.isNext }) {
            return next.id
        }
        let now = Date()
        return prayers.first(where: { $0.time > now && $0.name.isSalat })?.id
            ?? prayers.first(where: { $0.time > now })?.id
    }

    private func prayerTimeline(prayers: [PrayerEntry], isLive: Bool, title: String) -> some View {
        let focusedId = focusedPrayerId(in: prayers)

        return VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            scheduleHeader(title: title)

            VStack(spacing: 0) {
                ForEach(Array(prayers.enumerated()), id: \.element.id) { index, prayer in
                    if prayer.id == focusedId {
                        focusedPrayerRow(prayer, isLive: isLive)
                    } else {
                        compactPrayerRow(prayer, isLive: isLive)

                        if index < prayers.count - 1,
                           prayers[index + 1].id != focusedId {
                            Divider()
                                .overlay(Theme.Colors.divider.opacity(0.6))
                                .padding(.leading, 56)
                        }
                    }
                }
            }
            .frame(maxHeight: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous))
            .glassCard(radius: Theme.Radius.lg, padding: 0)
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func compactPrayerRow(_ prayer: PrayerEntry, isLive: Bool) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            Image(systemName: prayer.name.icon)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(prayer.isPassed ? Theme.Colors.textTertiary.opacity(0.7) : Theme.Colors.textSecondary)
                .frame(width: 24)

            Text(prayer.name.localizedName)
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(prayer.isPassed ? Theme.Colors.textTertiary : Theme.Colors.textPrimary)
                .lineLimit(1)

            Spacer()

            VStack(alignment: .trailing, spacing: 1) {
                Text(prayer.formattedTime)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(prayer.isPassed ? Theme.Colors.textTertiary : Theme.Colors.textPrimary)

                if let iqama = prayer.formattedIqamaTime {
                    Text("\(String(localized: "Iqama", bundle: LanguageManager.bundle)) \(iqama)")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(Theme.Colors.textTertiary.opacity(0.8))
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 8)
        .frame(minHeight: 48, maxHeight: .infinity)
    }

    private func focusedPrayerRow(_ prayer: PrayerEntry, isLive: Bool) -> some View {
        HStack(alignment: .center, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 5) {
                Text(prayer.isCurrent
                    ? String(localized: "It's time!", bundle: LanguageManager.bundle).uppercased()
                    : String(localized: "Next prayer", bundle: LanguageManager.bundle).uppercased())
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(1.5)
                    .foregroundStyle(prayer.name.heroInk.opacity(0.7))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                HStack(spacing: 8) {
                    Image(systemName: prayer.name.icon)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(prayer.name.heroAccent)
                    Text(prayer.name.localizedName)
                        .font(.system(size: 25, weight: .bold, design: .rounded))
                        .foregroundStyle(prayer.name.heroInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }

                if let iqama = prayer.formattedIqamaTime {
                    Text("\(String(localized: "Iqama", bundle: LanguageManager.bundle)) \(iqama)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(prayer.name.heroInk.opacity(0.72))
                }

                if isLive, let travel = viewModel.travelInfo, travel.leaveDate > Date() {
                    Button {
                        showDirectionsOptions = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: travel.isWalking ? "figure.walk" : "car.fill")
                                .font(.system(size: 10, weight: .semibold))
                            Text("\(travel.etaMinutes) min · \(String(localized: "Leave by", bundle: LanguageManager.bundle)) \(travel.formattedLeaveTime)")
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 8, weight: .bold))
                                .opacity(0.7)
                        }
                        .foregroundStyle(prayer.name.heroAccent)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .confirmationDialog(
                        String(localized: "Get directions", bundle: LanguageManager.bundle),
                        isPresented: $showDirectionsOptions,
                        titleVisibility: .visible
                    ) {
                        ForEach(DirectionsApp.allCases, id: \.title) { app in
                            Button(app.title) {
                                let mosque = viewModel.savedMosques.indices.contains(viewModel.currentMosqueIndex)
                                    ? viewModel.savedMosques[viewModel.currentMosqueIndex]
                                    : nil
                                if let url = app.url(
                                    latitude: mosque?.latitude,
                                    longitude: mosque?.longitude,
                                    address: mosque?.localisation
                                ) {
                                    openURL(url)
                                }
                            }
                        }
                    }
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 5) {
                Text(prayer.formattedTime)
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(prayer.name.heroInk)

                if isLive && !prayer.isCurrent && !viewModel.isShowingTomorrowSchedule {
                    Text(viewModel.formattedCountdown)
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundStyle(prayer.name.heroAccent)
                        .contentTransition(.numericText())
                        .animation(.linear(duration: 0.3), value: viewModel.formattedCountdown)
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 18)
        .background(
            LinearGradient(
                colors: prayer.name.gradientColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .overlay(
                Circle()
                    .fill(Theme.Colors.accentWarm)
                    .frame(width: 140, height: 140)
                    .blur(radius: 50)
                    .offset(x: 110, y: 40)
                    .opacity(0.25)
            )
            .clipped()
        )
    }

    private func nearestMosqueSuggestion(for mosque: SavedMosque) -> some View {
        let name = viewModel.nameIsArabic(mosque.name)
            ? viewModel.translateArabicName(mosque.name)
            : mosque.name

        return HStack(spacing: Theme.Spacing.sm) {
            Image(systemName: "location.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.Colors.primary)

            Text("\(name) \(String(localized: "is closer to you", bundle: LanguageManager.bundle))")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(Theme.Colors.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Spacer()

            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                    viewModel.acceptMosqueSuggestion()
                }
            } label: {
                Text("Switch", bundle: LanguageManager.bundle)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Theme.Colors.primary)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            Button {
                withAnimation(.easeOut(duration: 0.2)) {
                    viewModel.dismissMosqueSuggestion()
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Theme.Colors.textTertiary)
                    .frame(width: 22, height: 22)
                    .background(Theme.Colors.textTertiary.opacity(0.1))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.vertical, 10)
        .glassCard(radius: Theme.Radius.md, padding: 0)
    }

    private func shareTimetable() {
        let card = TimetableShareCard(
            mosqueName: viewModel.displayMosqueName,
            prayers: viewModel.prayers
        )
        guard let image = ImageRendererService.render(card) else { return }
        ImageRendererService.shareBranded(image: image)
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



    @ViewBuilder
    private var eidPrayerBanner: some View {
        let times = [viewModel.aidPrayerTime, viewModel.aidPrayerTime2].compactMap { $0 }
        if !times.isEmpty && viewModel.isEidPeriod {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Salat al-Eid", bundle: LanguageManager.bundle)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)

                    Text(times.count > 1 ? "\(times.count) \(String(localized: "sessions", bundle: LanguageManager.bundle))" : String(localized: "Prayer time", bundle: LanguageManager.bundle))
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.7))
                }

                Spacer()

                HStack(spacing: 14) {
                    ForEach(Array(times.enumerated()), id: \.offset) { idx, time in
                        if idx > 0 {
                            Rectangle()
                                .fill(.white.opacity(0.2))
                                .frame(width: 0.5, height: 24)
                        }

                        VStack(spacing: 2) {
                            Text(time)
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)

                            if times.count > 1 {
                                Text(idx == 0 ? String(localized: "1st", bundle: LanguageManager.bundle) : String(localized: "2nd", bundle: LanguageManager.bundle))
                                    .font(.system(size: 9, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.6))
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Theme.Colors.accentWarm, Theme.Colors.secondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
        }
    }

    @ViewBuilder
    private var howToPrayCard: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack(spacing: Theme.Spacing.sm) {
                Image("ruku")
                    .resizable()
                    .renderingMode(.template)
                    .scaledToFit()
                    .frame(width: 18, height: 18)
                    .foregroundStyle(Theme.Colors.primary)

                Text("How to pray?", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(Theme.Colors.textPrimary)

                Spacer()
            }

            HStack(spacing: Theme.Spacing.sm) {
                ForEach(PrayerHowToItem.all) { item in
                    Button {
                        prayerHowTo = item
                    } label: {
                        VStack(spacing: 5) {
                            Image(systemName: item.icon)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Theme.Colors.accentWarm)

                            Text(item.localizedName)
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundStyle(Theme.Colors.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)

                            HStack(spacing: 2.5) {
                                ForEach(0..<item.rakat, id: \.self) { _ in
                                    Circle()
                                        .fill(Theme.Colors.primary.opacity(0.55))
                                        .frame(width: 4, height: 4)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: Theme.Radius.md)
                                .fill(Theme.Colors.background)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(Theme.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.lg)
                .fill(Theme.Colors.surface)
        )
        .sheet(item: $prayerHowTo) { item in
            PrayerHowToSheet(item: item)
        }
    }

    private var mawaqitCredit: some View {
        HStack(spacing: 4) {
            Image(systemName: "heart.fill")
                .font(.system(size: 8))
                .foregroundStyle(Theme.Colors.textTertiary.opacity(0.5))

            Text(String(localized: "Prayer times powered by", bundle: LanguageManager.bundle))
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
