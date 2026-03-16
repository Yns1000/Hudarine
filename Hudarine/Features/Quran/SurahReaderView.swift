import SwiftUI
import SwiftData

struct SelectedTajweed: Identifiable {
    let id = UUID()
    let rule: TajweedRule
    let word: String?
}

struct SurahReaderView: View {
    let surah: Surah
    @State private var viewModel: SurahReaderViewModel
    @State private var showSettings = false
    @State private var showTajweedGuide = false
    @State private var selectedTajweed: SelectedTajweed?
    @Environment(\.modelContext) private var modelContext

    init(surah: Surah) {
        self.surah = surah
        _viewModel = State(initialValue: SurahReaderViewModel(surah: surah))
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
        }
        .animation(.easeInOut(duration: 0.3), value: isPlayerVisible)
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
                .presentationDetents([.height(420), .medium])
                .presentationDragIndicator(.visible)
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
        VStack(spacing: Theme.Spacing.lg) {
            Spacer()
            ProgressView()
                .controlSize(.large)
                .tint(Theme.Colors.primary)
            Text("Loading \(surah.englishName)…")
                .font(Theme.Typography.callout)
                .foregroundStyle(Theme.Colors.textSecondary)
            Spacer()
        }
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
                Text("Content Unavailable")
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
                Text("Try Again")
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
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.md)
                }
                .padding(.bottom, isPlayerVisible ? 140 : 100)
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

            Text(surah.englishNameTranslation)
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
                    Text(surah.revelationType)
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.Colors.textTertiary)
                Text("•")
                    .foregroundStyle(Theme.Colors.textTertiary)
                Text("\(surah.numberOfAyahs) verses")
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
                        Text("Tap to reveal")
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
                .fill(.ultraThinMaterial)
        }
        .overlay {
            if isActive {
                RoundedRectangle(cornerRadius: Theme.Radius.md, style: .continuous)
                    .strokeBorder(Theme.Colors.primary.opacity(0.5), lineWidth: 1.5)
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
            
            Spacer(minLength: 0)

            Button {
                selectedTajweed = nil
            } label: {
                Text("Got it")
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
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(
            ZStack {
                Theme.Colors.surface.ignoresSafeArea()
                
                rule.color.opacity(0.08)
                    .blur(radius: 50)
                    .offset(y: -100)
            }
        )
    }

    @ViewBuilder
    private var tajweedHint: some View {
        if viewModel.settings.enableTajweed {
            HStack(spacing: 6) {
                Image(systemName: "hand.tap")
                    .font(.system(size: 11, weight: .semibold))
                Text("Tap colored text to learn the Tajweed rule")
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

                Text("Hifz Mode")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.accentWarm)

                Text("— Tap a verse to reveal, repeat: \(viewModel.audioPlayer.repeatMode.label)")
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
        HStack(spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(surah.englishName)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .lineLimit(1)
                if let idx = viewModel.audioPlayer.currentAyahIndex, idx < viewModel.ayahs.count {
                    Text("Verse \(viewModel.ayahs[idx].numberInSurah)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }

            Spacer()

            HStack(spacing: Theme.Spacing.sm) {
                if viewModel.isHifzModeActive {
                    repeatModeButton
                }

                Button { viewModel.playPrevious() } label: {
                    Image(systemName: "backward.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textPrimary)
                }

                Button {
                    if viewModel.audioPlayer.isPlaying {
                        viewModel.pause()
                    } else if let idx = viewModel.audioPlayer.currentAyahIndex {
                        viewModel.playAll(from: idx)
                    }
                } label: {
                    Image(systemName: viewModel.audioPlayer.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(Theme.Colors.textPrimary)
                        .frame(width: 44, height: 44)
                        .background(Theme.Colors.primary.opacity(0.15))
                        .clipShape(Circle())
                }

                Button { viewModel.playNext() } label: {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textPrimary)
                }

                Button { viewModel.stopPlayback() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Theme.Colors.textTertiary)
                }
            }
        }
        .padding(.horizontal, Theme.Spacing.lg)
        .padding(.vertical, 14)
        .background {
            ZStack {
                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                    .fill(.ultraThinMaterial)
                RoundedRectangle(cornerRadius: Theme.Radius.lg, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(0.3), .white.opacity(0.05)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.5
                    )
            }
        }
        .shadow(color: .black.opacity(0.15), radius: 20, x: 0, y: -5)
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.bottom, Theme.Spacing.sm)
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
                Text(viewModel.isAutoPlaying ? "Stop" : "Play All")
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
