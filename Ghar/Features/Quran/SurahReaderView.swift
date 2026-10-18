import SwiftUI
import SwiftData

struct SelectedTajweed: Identifiable {
    let id = UUID()
    let rule: TajweedRule
    let word: String?
}

enum QuranDeepLink {
    static var pendingAyah: Int?
}

struct SurahReaderView: View {
    let surah: Surah
    let initialAyah: Int?
    @State private var viewModel: SurahReaderViewModel
    @State private var showSettings = false
    @State private var showTajweedGuide = false
    @State private var tajweedSheetHeight: CGFloat = 380
    @State private var selectedTajweed: SelectedTajweed?
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @State private var resumeMarkerAyah: Int?
    @State private var tafsirTarget: QuranExcerptTarget?
    @State private var didJumpToInitial = false

    init(surah: Surah, initialAyah: Int? = nil) {
        self.surah = surah
        self.initialAyah = initialAyah ?? QuranDeepLink.pendingAyah
        QuranDeepLink.pendingAyah = nil
        _viewModel = State(initialValue: SurahReaderViewModel(surah: surah))
    }

    private func jumpToInitialIfNeeded(proxy: ScrollViewProxy) -> Bool {
        guard let target = initialAyah, !didJumpToInitial else { return false }
        didJumpToInitial = true
        for delay in [0.3, 0.7, 1.2, 1.8] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                withAnimation(.easeInOut(duration: 0.3)) {
                    proxy.scrollTo(target, anchor: .top)
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            viewModel.isPositionRestored = true
        }
        return true
    }

    private var isPlayerVisible: Bool {
        viewModel.audioPlayer.currentAyahIndex != nil
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                if viewModel.isLoading {
                    loadingState
                } else if let error = viewModel.errorMessage {
                    errorState(message: error)
                } else {
                    readerContent
                }
            }

            if isPlayerVisible {
                stickyPlayer
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .background(
            LinearGradient(
                colors: [Theme.Colors.primaryLight.opacity(0.06), Theme.Colors.background],
                startPoint: .top,
                endPoint: .center
            )
            .ignoresSafeArea()
        )
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 8) {
                    downloadButton
                    hifzToggleButton
                    tajweedGuideButton
                    settingsButton
                    playAllButton
                }
            }
        }
        .onAppear {
            viewModel.configure(modelContext: modelContext)
            viewModel.loadSurahDetail()
            viewModel.loadEditions()
            QuranReadingTracker.shared.beginSession()
        }
        .onDisappear {
            QuranReadingTracker.shared.endSession()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                QuranReadingTracker.shared.beginSession()
            } else {
                QuranReadingTracker.shared.endSession()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: isPlayerVisible)
        .sheet(item: $tafsirTarget) { target in
            TafsirSheet(surah: target.surah, ayah: target.ayah)
        }
        .sheet(isPresented: $showSettings) {
            QuranSettingsSheet(
                settings: viewModel.settings,
                availableReciters: viewModel.availableReciters,
                availableTranslations: viewModel.availableTranslations,
                onReciterChanged: { viewModel.reloadAfterSettingsChange() },
                onTranslationChanged: { viewModel.reloadAfterSettingsChange() },
                onTajweedChanged: { viewModel.reloadAfterSettingsChange() }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showTajweedGuide) {
            TajweedGuideSheet()
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $selectedTajweed) { tajweed in
            tajweedExplanationSheet(tajweed: tajweed)
                .presentationDetents([.height(tajweedSheetHeight)])
                .presentationDragIndicator(.visible)
                .presentationBackground {
                    ZStack {
                        Theme.Colors.surface

                        tajweed.rule.color.opacity(0.08)
                            .blur(radius: 50)
                            .offset(y: -100)
                    }
                }
        }
    }

    private var tajweedGuideButton: some View {
        Button { showTajweedGuide = true } label: {
            Image(systemName: "book.pages")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.Colors.primary)
                .padding(6)
                .background(Theme.Colors.primary.opacity(0.12))
                .clipShape(Circle())
        }
    }

    private var downloadButton: some View {
        Button {
            if viewModel.isSurahCached {
                viewModel.deleteSurah()
            } else if !viewModel.isDownloading {
                viewModel.downloadSurah()
            }
        } label: {
            Group {
                if viewModel.isDownloading {
                    ZStack {
                        Circle()
                            .stroke(Theme.Colors.primary.opacity(0.2), lineWidth: 2)
                        Circle()
                            .trim(from: 0, to: viewModel.downloadProgress)
                            .stroke(Theme.Colors.primary, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .animation(.linear(duration: 0.1), value: viewModel.downloadProgress)
                    }
                    .frame(width: 14, height: 14)
                } else {
                    Image(systemName: viewModel.isSurahCached ? "trash.fill" : "icloud.and.arrow.down")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(viewModel.isSurahCached ? .red : Theme.Colors.primary)
                }
            }
            .padding(6)
            .background((viewModel.isSurahCached ? Color.red : Theme.Colors.primary).opacity(0.12))
            .clipShape(Circle())
        }
        .disabled(viewModel.isDownloading)
    }

    private var hifzToggleButton: some View {
        Button { viewModel.toggleHifzMode() } label: {
            Image(systemName: viewModel.isHifzModeActive ? "brain.head.profile.fill" : "brain.head.profile")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(viewModel.isHifzModeActive ? Theme.Colors.accentWarm : Theme.Colors.primary)
                .padding(6)
                .background(
                    (viewModel.isHifzModeActive ? Theme.Colors.accentWarm : Theme.Colors.primary).opacity(0.12)
                )
                .clipShape(Circle())
        }
    }

    private var settingsButton: some View {
        Button { showSettings = true } label: {
            Image(systemName: "gearshape")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.Colors.primary)
                .padding(6)
                .background(Theme.Colors.primary.opacity(0.12))
                .clipShape(Circle())
        }
    }

    private var loadingState: some View {
        GharLoadingView("\(String(localized: "Loading…", bundle: LanguageManager.bundle)) \(surah.englishName)")
    }

    private func errorState(message: String) -> some View {
        VStack(spacing: Theme.Spacing.xl) {
            Spacer()
            
            ZStack {
                Circle()
                    .fill(Theme.Colors.warning.opacity(0.1))
                    .frame(width: 80, height: 80)
                
                Image(systemName: "wifi.slash")
                    .font(.system(size: 32, weight: .medium))
                    .foregroundStyle(Theme.Colors.warning)
            }
            
            VStack(spacing: 8) {
                Text("Content Unavailable", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.title2)
                    .foregroundStyle(Theme.Colors.textPrimary)
                
                Text(message)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            
            Button {
                viewModel.ayahs = []
                viewModel.loadSurahDetail()
            } label: {
                Text("Try Again", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Theme.Colors.primary)
                    .clipShape(Capsule())
                    .shadow(color: Theme.Colors.primary.opacity(0.3), radius: 8, y: 4)
            }
            .padding(.horizontal, 48)
            .padding(.top, Theme.Spacing.sm)
            
            Spacer()
        }
    }

    private var readerContent: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    surahHeader
                    bismillahSection

                    tajweedHint
                    hifzHint

                    LazyVStack(spacing: Theme.Spacing.sm) {
                        ForEach(Array(viewModel.ayahs.enumerated()), id: \.element.id) { index, ayah in
                            ayahCard(ayah: ayah, index: index)
                                .id(ayah.numberInSurah)
                                .onAppear { viewModel.ayahDidAppear(ayah.numberInSurah) }
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.md)
                }
                .padding(.bottom, isPlayerVisible ? 250 : 100)
            }
            .onAppear {
                guard !viewModel.isLoading, !viewModel.ayahs.isEmpty else { return }
                _ = jumpToInitialIfNeeded(proxy: proxy)
            }
            .onChange(of: viewModel.isLoading) { _, loading in
                guard !loading, !viewModel.ayahs.isEmpty else { return }
                if jumpToInitialIfNeeded(proxy: proxy) { return }
                resumeMarkerAyah = viewModel.savedReadingAyah
                if let target = viewModel.savedReadingAyah {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        withAnimation(.easeInOut(duration: 0.35)) {
                            proxy.scrollTo(target, anchor: .top)
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                            viewModel.isPositionRestored = true
                        }
                    }
                } else {
                    viewModel.isPositionRestored = true
                }
            }
            .environment(\.openURL, OpenURLAction { url in
                if url.scheme == "tajweed", let ruleCode = url.host {
                    if let rule = TajweedRule(rawValue: ruleCode) {
                        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
                        let word = components?.queryItems?.first(where: { $0.name == "word" })?.value
                        selectedTajweed = SelectedTajweed(rule: rule, word: word)
                    }
                    return .handled
                }
                return .systemAction
            })
            .onChange(of: viewModel.audioPlayer.currentAyahIndex) { _, newIndex in
                guard let newIndex = newIndex,
                      newIndex < viewModel.ayahs.count else { return }
                withAnimation(.easeInOut(duration: 0.8)) {
                    proxy.scrollTo(viewModel.ayahs[newIndex].numberInSurah, anchor: .center)
                }
                QuranViewModel.saveLastRead(
                    surahNumber: surah.number,
                    surahName: surah.englishName,
                    ayahNumber: viewModel.ayahs[newIndex].numberInSurah
                )
                viewModel.recordAyahRead(at: newIndex)
            }
        }
    }

    private var surahHeader: some View {
        VStack(spacing: 6) {
            Text(surah.englishName)
                .font(Theme.Typography.title)
                .foregroundStyle(Theme.Colors.textPrimary)

            Text(surah.name)
                .font(.system(size: 36, weight: .regular, design: .serif))
                .foregroundStyle(Theme.Colors.primary)

            Text(surah.localizedTranslation)
                .font(Theme.Typography.callout)
                .foregroundStyle(Theme.Colors.textSecondary)

            HStack(spacing: Theme.Spacing.sm) {
                HStack(spacing: 4) {
                    Image(surah.revelationType == "Meccan" ? "Kaaba-02" : "mosque-02")
                        .renderingMode(.template)
                        .resizable()
                        .interpolation(.high)
                        .antialiased(true)
                        .scaledToFit()
                        .frame(width: 14, height: 14)
                    Text(surah.localizedRevelationType)
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.Colors.textTertiary)
                Text("•")
                    .foregroundStyle(Theme.Colors.textTertiary)
                Text("\(surah.numberOfAyahs) \(String(localized: "verses", bundle: LanguageManager.bundle))")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
        }
        .padding(.vertical, Theme.Spacing.md)
    }

    @ViewBuilder
    private var bismillahSection: some View {
        if surah.number != 1 && surah.number != 9 {
            Text("بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ")
                .font(.system(size: 32, weight: .regular, design: .serif))
                .foregroundStyle(Theme.Colors.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Theme.Spacing.md)
                .padding(.horizontal, Theme.Spacing.md)
        }
    }

    private func ayahCard(ayah: AyahViewData, index: Int) -> some View {
        let isActive = viewModel.audioPlayer.currentAyahIndex == index && viewModel.audioPlayer.isPlaying
        let isBookmarked = viewModel.isBookmarked(ayah)
        let fontSize = viewModel.settings.arabicFontSize
        let isHifzBlurred = viewModel.isHifzModeActive && !viewModel.isRevealed(at: index)

        return VStack(spacing: Theme.Spacing.sm) {
            ZStack {
                VStack(spacing: Theme.Spacing.sm) {
                    if viewModel.settings.enableTajweed {
                        TajweedTextView(rawText: ayah.arabicText, fontSize: fontSize)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text(ayah.arabicText)
                            .font(.system(size: fontSize, weight: .regular, design: .serif))
                            .foregroundStyle(Theme.Colors.textPrimary)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .environment(\.layoutDirection, .rightToLeft)
                            .lineSpacing(12)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if viewModel.settings.showTranslation && !ayah.translationText.isEmpty {
                        Text(ayah.translationText)
                            .font(.system(size: 14, weight: .regular))
                            .foregroundStyle(Theme.Colors.textSecondary)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .blur(radius: isHifzBlurred ? 10 : 0)
                .animation(.easeInOut(duration: 0.3), value: isHifzBlurred)

                if isHifzBlurred {
                    VStack(spacing: 6) {
                        Image(systemName: "eye.slash.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(Theme.Colors.primary.opacity(0.6))
                        Text("Tap to reveal", bundle: LanguageManager.bundle)
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                if viewModel.isHifzModeActive {
                    viewModel.toggleReveal(at: index)
                }
            }

            if isActive {
                HStack(spacing: 6) {
                    ProgressView(value: viewModel.audioPlayer.progress)
                        .tint(Theme.Colors.accentWarm)
                        .scaleEffect(y: 0.6)

                    if viewModel.isHifzModeActive {
                        Text("\(viewModel.audioPlayer.currentRepeatCount)/\(viewModel.audioPlayer.repeatMode.label)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(Theme.Colors.accentWarm)
                    }
                }
                .padding(.top, 4)
            }

            HStack {
                ayahNumberBadge(ayah.numberInSurah)

                Spacer()

                if !ayah.audioUrl.isEmpty {
                    Button {
                        viewModel.toggleAyah(at: index)
                    } label: {
                        Image(systemName: isActive ? "pause.circle.fill" : "play.circle")
                            .font(.system(size: 22))
                            .foregroundStyle(isActive ? Theme.Colors.accentWarm : Theme.Colors.textTertiary)
                    }
                }

                Button {
                    tafsirTarget = QuranExcerptTarget(surah: surah.number, ayah: ayah.numberInSurah)
                } label: {
                    Image(systemName: "text.book.closed")
                        .font(.system(size: 16))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
                .padding(.trailing, 2)

                Button {
                    shareAyah(ayah)
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 16))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
                .padding(.trailing, 2)

                Button {
                    viewModel.toggleBookmark(for: ayah)
                } label: {
                    Image(systemName: isBookmarked ? "heart.fill" : "heart")
                        .font(.system(size: 18))
                        .foregroundStyle(isBookmarked ? Theme.Colors.error : Theme.Colors.textTertiary)
                }
            }
            .padding(.top, 4)
        }
        .padding(Theme.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        }
        .overlay {
            if isActive {
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .strokeBorder(Theme.Colors.primary.opacity(0.5), lineWidth: 1.5)
            }
        }
        .overlay(alignment: .topTrailing) {
            if ayah.numberInSurah == resumeMarkerAyah {
                HStack(spacing: 4) {
                    Image(systemName: "bookmark.fill")
                        .font(.system(size: 9, weight: .bold))
                    Text("Resume", bundle: LanguageManager.bundle)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                }
                .foregroundStyle(Theme.Colors.inkOnWarm)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Capsule().fill(Theme.Colors.accentWarm))
                .offset(x: -10, y: -8)
            }
        }
        .overlay {
            if viewModel.isHifzModeActive && !viewModel.isRevealed(at: index) {
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .strokeBorder(Theme.Colors.accentWarm.opacity(0.3), lineWidth: 1)
            }
        }
        .shadow(
            color: isActive ? Theme.Colors.primary.opacity(0.25) : .clear,
            radius: isActive ? 15 : 0,
            x: 0,
            y: isActive ? 6 : 0
        )
        .animation(.easeInOut(duration: 0.25), value: isActive)
        .animation(.easeInOut(duration: 0.2), value: isBookmarked)
    }

    private func shareAyah(_ ayah: AyahViewData) {
        let reference = "\(surah.englishName) · \(String(localized: "Verse", bundle: LanguageManager.bundle)) \(ayah.numberInSurah)"
        let card = AyahShareCard(
            arabic: TajweedParser.plainText(from: ayah.arabicText),
            translation: ayah.translationText,
            reference: reference
        )
        guard let image = ImageRendererService.render(card) else { return }
        ImageRendererService.shareBranded(image: image)
    }

    private func ayahNumberBadge(_ number: Int) -> some View {
        ZStack {
            Circle()
                .fill(Theme.Colors.primary.opacity(0.08))
                .frame(width: 28, height: 28)
            Text("\(number)")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.primary)
        }
    }

    private func tajweedExplanationSheet(tajweed: SelectedTajweed) -> some View {
        let rule = tajweed.rule
        return VStack(spacing: 24) {
            VStack(spacing: 12) {
                if let word = tajweed.word, !word.isEmpty {
                    TajweedTextView(
                        rawText: word,
                        fontSize: 42,
                        interactive: false,
                        isCentered: true,
                        highlightRule: rule
                    )
                    .padding(.bottom, 8)
                }
                
                Text(rule.displayName)
                    .font(.system(size: 24, weight: .bold, design: .serif))
                    .foregroundStyle(Theme.Colors.textPrimary)
                
                Text(rule.rawValue.uppercased())
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(rule.color)
                    .clipShape(Capsule())
                    .shadow(color: rule.color.opacity(0.4), radius: 8, y: 4)
            }
            .padding(.top, 24)
            
            Text(rule.ruleDescription)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Theme.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(6)
                .padding(.horizontal, 24)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                selectedTajweed = nil
            } label: {
                Text("Got it", bundle: LanguageManager.bundle)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(rule.color)
                    .clipShape(Capsule())
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .background(
            GeometryReader { geometry in
                Color.clear
                    .onAppear { tajweedSheetHeight = geometry.size.height + 20 }
                    .onChange(of: geometry.size.height) { _, newHeight in
                        tajweedSheetHeight = newHeight + 20
                    }
            }
        )
    }

    @ViewBuilder
    private var tajweedHint: some View {
        if viewModel.settings.enableTajweed {
            HStack(spacing: 6) {
                Image(systemName: "hand.tap")
                    .font(.system(size: 11, weight: .semibold))
                Text("Tap colored text to learn the Tajweed rule", bundle: LanguageManager.bundle)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
            }
            .foregroundStyle(Theme.Colors.textTertiary)
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.bottom, Theme.Spacing.xs)
        }
    }

    @ViewBuilder
    private var hifzHint: some View {
        if viewModel.isHifzModeActive {
            HStack(spacing: 8) {
                Image(systemName: "brain.head.profile.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.Colors.accentWarm)

                Text("Hifz Mode", bundle: LanguageManager.bundle)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.accentWarm)

                Text(String(localized: "Tap a verse to reveal, repeat: ", bundle: LanguageManager.bundle) + viewModel.audioPlayer.repeatMode.label)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Theme.Colors.accentWarm.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.sm, style: .continuous))
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.bottom, Theme.Spacing.sm)
        }
    }

    private var stickyPlayer: some View {
        QuranPlayerBar(
            title: surah.englishName,
            subtitle: currentVerseSubtitle,
            onPrevious: { viewModel.playPrevious() },
            onNext: { viewModel.playNext() },
            onPlayPause: {
                if viewModel.audioPlayer.isPlaying {
                    viewModel.pause()
                } else if let idx = viewModel.audioPlayer.currentAyahIndex {
                    viewModel.playAll(from: idx)
                }
            },
            onDismiss: { viewModel.stopPlayback() },
            trailingAccessory: {
                if viewModel.isHifzModeActive {
                    repeatModeButton
                }
            }
        )
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.bottom, 98)
    }

    private var currentVerseSubtitle: String? {
        guard let idx = viewModel.audioPlayer.currentAyahIndex, idx < viewModel.ayahs.count else { return nil }
        return "\(String(localized: "Verse", bundle: LanguageManager.bundle)) \(viewModel.ayahs[idx].numberInSurah)"
    }

    private var repeatModeButton: some View {
        Button { viewModel.cycleRepeatMode() } label: {
            Text(viewModel.audioPlayer.repeatMode.label)
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundStyle(Theme.Colors.accentWarm)
                .frame(width: 34, height: 28)
                .background(Theme.Colors.accentWarm.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
    }

    private var playAllButton: some View {
        Button {
            if viewModel.isAutoPlaying {
                viewModel.stopPlayback()
            } else {
                let startIndex = viewModel.audioPlayer.currentAyahIndex ?? 0
                viewModel.playAll(from: startIndex)
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: viewModel.isAutoPlaying ? "stop.fill" : "play.fill")
                    .font(.system(size: 12, weight: .bold))
                Text(viewModel.isAutoPlaying ? String(localized: "Stop", bundle: LanguageManager.bundle) : String(localized: "Play All", bundle: LanguageManager.bundle))
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(viewModel.isAutoPlaying ? Theme.Colors.error : Theme.Colors.primary)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                (viewModel.isAutoPlaying ? Theme.Colors.error : Theme.Colors.primary).opacity(0.12)
            )
            .clipShape(Capsule())
        }
    }
}
