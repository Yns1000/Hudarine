import SwiftUI
import AVFoundation

enum ProphetStoryProgress {
    static func key(_ storyId: String) -> String { "storyProgress_\(storyId)" }
    static func pinKey(_ storyId: String) -> String { "storyProgressPinned_\(storyId)" }

    static func furthestChapter(_ storyId: String) -> Int {
        UserDefaults.standard.integer(forKey: key(storyId))
    }

    static func isPinned(_ storyId: String) -> Bool {
        UserDefaults.standard.bool(forKey: pinKey(storyId))
    }

    static func advance(_ storyId: String, to chapterIndex: Int) {
        guard !isPinned(storyId) else { return }
        if chapterIndex > furthestChapter(storyId) {
            UserDefaults.standard.set(chapterIndex, forKey: key(storyId))
        }
    }

    static func pin(_ storyId: String, at chapterIndex: Int) {
        UserDefaults.standard.set(chapterIndex, forKey: key(storyId))
        UserDefaults.standard.set(true, forKey: pinKey(storyId))
    }

    static func unpin(_ storyId: String) {
        UserDefaults.standard.set(false, forKey: pinKey(storyId))
    }
}

struct ProphetStoryReaderView: View {
    let story: ProphetStory
    @State private var viewModel = ProphetStoryReaderViewModel()
    @State private var quranTarget: QuranExcerptTarget?
    @State private var hadithTarget: ProphetStory.HadithRef?
    @State private var tafsirTarget: QuranExcerptTarget?
    @State private var bookmarkTick = false

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    ForEach(Array(story.chapters.enumerated()), id: \.offset) { index, chapter in
                        chapterSection(chapter, index: index)
                            .id(index)
                            .onAppear { ProphetStoryProgress.advance(story.id, to: index) }
                    }
                }
                .padding(.horizontal, Theme.Spacing.md)
                .padding(.top, Theme.Spacing.md)
                .padding(.bottom, 110)
            }
            .task {
                await viewModel.preloadAll(story.chapters.flatMap { $0.verses })
            }
            .onAppear {
                let saved = ProphetStoryProgress.furthestChapter(story.id)
                guard saved > 0, saved < story.chapters.count else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        proxy.scrollTo(saved, anchor: .top)
                    }
                }
            }
        }
        .background(Theme.Colors.background)
        .navigationTitle(story.name)
        .navigationBarTitleDisplayMode(.large)
        .sheet(item: $quranTarget) { target in
            QuranExcerptSheet(surahNumber: target.surah, ayah: target.ayah)
        }
        .sheet(item: $hadithTarget) { ref in
            HadithExcerptSheet(ref: ref)
        }
        .sheet(item: $tafsirTarget) { target in
            TafsirSheet(surah: target.surah, ayah: target.ayah)
        }
        .onDisappear { viewModel.stopAudio() }
    }

    @ViewBuilder
    private func chapterSection(_ chapter: ProphetStory.Chapter, index: Int) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            chapterHeader(chapter, index: index)

            if chapter.trame.value.isEmpty {
                Text("Introduction being written", bundle: LanguageManager.bundle)
                    .font(Theme.Typography.caption)
                    .italic()
                    .foregroundStyle(Theme.Colors.textSecondary.opacity(0.7))
            } else {
                Text(chapter.trame.value)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            ForEach(chapter.verses, id: \.self) { range in
                verseRangeView(range)
            }

            ForEach(chapter.hadiths ?? [], id: \.self) { ref in
                hadithCard(ref)
            }
        }
    }

    private func chapterHeader(_ chapter: ProphetStory.Chapter, index: Int) -> some View {
        let isBookmarked = ProphetStoryProgress.isPinned(story.id)
            && ProphetStoryProgress.furthestChapter(story.id) == index

        return HStack(spacing: Theme.Spacing.sm) {
            Text("\(index + 1)")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Circle().fill(Theme.Colors.primary))

            Text(chapter.title.value.isEmpty ? rangesLabel(chapter.verses) : chapter.title.value)
                .font(Theme.Typography.headline)
                .foregroundStyle(Theme.Colors.textPrimary)

            Spacer()

            Button {
                if isBookmarked {
                    ProphetStoryProgress.unpin(story.id)
                } else {
                    ProphetStoryProgress.pin(story.id, at: index)
                }
                bookmarkTick.toggle()
                let generator = UIImpactFeedbackGenerator(style: .light)
                generator.impactOccurred()
            } label: {
                Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(isBookmarked ? Theme.Colors.accentWarm : Theme.Colors.textSecondary.opacity(0.4))
            }
            .buttonStyle(.plain)
            .id(bookmarkTick)
        }
    }

    private func rangesLabel(_ ranges: [ProphetStory.VerseRange]) -> String {
        ranges.map { range in
            if range.from == range.to {
                return String(format: String(localized: "Surah %lld, verse %lld", bundle: LanguageManager.bundle), range.surah, range.from)
            }
            return String(format: String(localized: "Surah %lld, verses %lld-%lld", bundle: LanguageManager.bundle), range.surah, range.from, range.to)
        }
        .joined(separator: " · ")
    }

    @ViewBuilder
    private func verseRangeView(_ range: ProphetStory.VerseRange) -> some View {
        switch viewModel.state(for: range) {
        case .loaded(let ayahs):
            VStack(spacing: Theme.Spacing.sm) {
                ForEach(ayahs) { ayah in
                    verseCard(ayah, range: range)
                }
            }
        case .failed:
            Button {
                Task { await viewModel.load(range) }
            } label: {
                Label {
                    Text("Retry", bundle: LanguageManager.bundle)
                } icon: {
                    Image(systemName: "arrow.clockwise")
                }
                .font(Theme.Typography.callout)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: Theme.Radius.md)
                        .fill(Theme.Colors.surface)
                )
            }
            .buttonStyle(.plain)
        case .loading:
            HStack {
                Spacer()
                ProgressView()
                Spacer()
            }
            .padding(.vertical, Theme.Spacing.md)
            .task { await viewModel.load(range) }
        }
    }

    private func verseCard(_ ayah: AyahViewData, range: ProphetStory.VerseRange) -> some View {
        let isPlaying = viewModel.isPlaying(range: range, ayah: ayah)

        return VStack(alignment: .trailing, spacing: Theme.Spacing.sm) {
            Text(TajweedParser.plainText(from: ayah.arabicText))
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(Theme.Colors.textPrimary)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .environment(\.layoutDirection, .rightToLeft)

            if LanguageManager.current.resolvedCode != "ar" {
                Text(ayah.translationText)
                    .font(Theme.Typography.body)
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: Theme.Spacing.sm) {
                Button {
                    viewModel.togglePlay(range: range, from: ayah)
                } label: {
                    Image(systemName: isPlaying ? "stop.fill" : "play.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(isPlaying ? .white : Theme.Colors.primary)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(isPlaying ? Theme.Colors.primary : Theme.Colors.primary.opacity(0.1)))
                }
                .buttonStyle(.plain)

                Button {
                    quranTarget = QuranExcerptTarget(surah: range.surah, ayah: ayah.numberInSurah)
                } label: {
                    Label {
                        Text("Open in Quran", bundle: LanguageManager.bundle)
                    } icon: {
                        Image(systemName: "book.fill")
                    }
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.Colors.primary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Theme.Colors.primary.opacity(0.1)))
                }
                .buttonStyle(.plain)

                Button {
                    tafsirTarget = QuranExcerptTarget(surah: range.surah, ayah: ayah.numberInSurah)
                } label: {
                    Text("Tafsir", bundle: LanguageManager.bundle)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.Colors.accentWarm)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Theme.Colors.accentWarm.opacity(0.12)))
                }
                .buttonStyle(.plain)

                Spacer()

                Text("\(range.surah):\(ayah.numberInSurah)")
                    .font(Theme.Typography.caption2)
                    .foregroundStyle(Theme.Colors.textSecondary.opacity(0.7))
            }
        }
        .padding(Theme.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: Theme.Radius.lg)
                .fill(Theme.Colors.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.lg)
                .stroke(isPlaying ? Theme.Colors.primary.opacity(0.4) : .clear, lineWidth: 1.5)
        )
    }

    private func hadithCard(_ ref: ProphetStory.HadithRef) -> some View {
        Button {
            hadithTarget = ref
        } label: {
            HStack(spacing: Theme.Spacing.sm) {
                Image(systemName: "quote.opening")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.Colors.accentWarm)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Related hadith", bundle: LanguageManager.bundle)
                        .font(Theme.Typography.caption2)
                        .foregroundStyle(Theme.Colors.textSecondary)
                    Text(ref.label)
                        .font(Theme.Typography.callout)
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.Colors.textPrimary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.Colors.textSecondary.opacity(0.5))
            }
            .padding(Theme.Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.lg)
                    .fill(Theme.Colors.accentWarm.opacity(0.08))
            )
        }
        .buttonStyle(.plain)
    }
}

struct QuranExcerptTarget: Identifiable {
    let surah: Int
    let ayah: Int
    var id: String { "\(surah):\(ayah)" }
}

struct QuranExcerptSheet: View {
    let surahNumber: Int
    let ayah: Int
    @State private var surah: Surah?
    @State private var failed = false

    var body: some View {
        NavigationStack {
            Group {
                if let surah {
                    SurahReaderView(surah: surah, initialAyah: ayah)
                } else if failed {
                    Text("Retry", bundle: LanguageManager.bundle)
                        .foregroundStyle(Theme.Colors.textSecondary)
                } else {
                    ProgressView()
                        .task { await load() }
                }
            }
        }
        .presentationDragIndicator(.visible)
    }

    private func load() async {
        if let cached = QuranService.shared.cachedSurahs.first(where: { $0.number == surahNumber }) {
            surah = cached
            return
        }
        if let fetched = try? await QuranService.shared.fetchSurahs().first(where: { $0.number == surahNumber }) {
            surah = fetched
        } else {
            failed = true
        }
    }
}

@Observable
final class ProphetStoryReaderViewModel {
    enum RangeState {
        case loading
        case loaded([AyahViewData])
        case failed
    }

    private var surahCache: [Int: [AyahViewData]] = [:]
    private var rangeStates: [ProphetStory.VerseRange: RangeState] = [:]
    private var inflightSurahs: Set<Int> = []

    private static var cacheDirectory: URL? {
        guard let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else { return nil }
        let dir = base.appendingPathComponent("GharTextCache", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func diskCacheURL(surah: Int) -> URL? {
        let translation = QuranSettingsManager.shared.selectedTranslation
        // v2 : caches regeneres apres le retrait de la Basmala en tete du verset 1
        return Self.cacheDirectory?.appendingPathComponent("surah-v2-\(surah)-\(translation).json")
    }

    private func readDisk(surah: Int) -> [AyahViewData]? {
        guard let url = diskCacheURL(surah: surah),
              let data = try? Data(contentsOf: url),
              let ayahs = try? JSONDecoder().decode([AyahViewData].self, from: data),
              !ayahs.isEmpty else { return nil }
        return ayahs
    }

    private func writeDisk(surah: Int, ayahs: [AyahViewData]) {
        guard let url = diskCacheURL(surah: surah),
              let data = try? JSONEncoder().encode(ayahs) else { return }
        try? data.write(to: url)
    }

    @MainActor
    func preloadAll(_ ranges: [ProphetStory.VerseRange]) async {
        for range in ranges {
            await load(range)
        }
    }

    private var player: AVPlayer?
    private var playQueue: [(key: String, url: URL)] = []
    private var endObserver: NSObjectProtocol?
    private var statusObservation: NSKeyValueObservation?
    var playingKey: String?

    func state(for range: ProphetStory.VerseRange) -> RangeState {
        rangeStates[range] ?? .loading
    }

    @MainActor
    func load(_ range: ProphetStory.VerseRange) async {
        if case .loaded = rangeStates[range] { return }

        if let cached = surahCache[range.surah] {
            rangeStates[range] = .loaded(slice(cached, range: range))
            return
        }

        if let disk = readDisk(surah: range.surah) {
            surahCache[range.surah] = disk
            rangeStates[range] = .loaded(slice(disk, range: range))
            return
        }

        if inflightSurahs.contains(range.surah) {
            for _ in 0..<40 {
                try? await Task.sleep(nanoseconds: 300_000_000)
                if let cached = surahCache[range.surah] {
                    rangeStates[range] = .loaded(slice(cached, range: range))
                    return
                }
                if !inflightSurahs.contains(range.surah) { break }
            }
        }

        inflightSurahs.insert(range.surah)
        defer { inflightSurahs.remove(range.surah) }

        for attempt in 0..<3 {
            if attempt > 0 {
                try? await Task.sleep(nanoseconds: UInt64(attempt) * 1_500_000_000)
            }
            do {
                let ayahs = try await QuranService.shared.fetchSurahDetails(
                    surahNumber: range.surah,
                    translationId: QuranSettingsManager.shared.selectedTranslation,
                    useTajweed: false
                )
                surahCache[range.surah] = ayahs
                writeDisk(surah: range.surah, ayahs: ayahs)
                rangeStates[range] = .loaded(slice(ayahs, range: range))
                return
            } catch {
                continue
            }
        }
        rangeStates[range] = .failed
    }

    private func slice(_ ayahs: [AyahViewData], range: ProphetStory.VerseRange) -> [AyahViewData] {
        ayahs.filter { $0.numberInSurah >= range.from && $0.numberInSurah <= range.to }
    }

    private func audioKey(_ range: ProphetStory.VerseRange, _ ayah: AyahViewData) -> String {
        "\(range.surah):\(range.from)-\(range.to):\(ayah.numberInSurah)"
    }

    func isPlaying(range: ProphetStory.VerseRange, ayah: AyahViewData) -> Bool {
        playingKey == audioKey(range, ayah)
    }

    func togglePlay(range: ProphetStory.VerseRange, from ayah: AyahViewData) {
        let key = audioKey(range, ayah)
        if playingKey == key {
            stopAudio()
            return
        }
        guard case .loaded(let ayahs) = state(for: range),
              let startIndex = ayahs.firstIndex(where: { $0.numberInSurah == ayah.numberInSurah })
        else { return }

        playQueue = ayahs[startIndex...].compactMap { item in
            guard let url = URL(string: item.audioUrl), !item.audioUrl.isEmpty else { return nil }
            return (audioKey(range, item), url)
        }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try? AVAudioSession.sharedInstance().setActive(true)
        playNextInQueue()
    }

    private func playNextInQueue() {
        removeEndObserver()
        guard !playQueue.isEmpty else {
            stopAudio()
            return
        }
        let next = playQueue.removeFirst()
        playingKey = next.key
        startItem(url: next.url, allowMirror: true)
    }

    private func startItem(url: URL, allowMirror: Bool) {
        removeEndObserver()
        let item = AVPlayerItem(url: url)
        player = AVPlayer(playerItem: item)
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            self?.playNextInQueue()
        }
        statusObservation = item.observe(\.status) { [weak self] observed, _ in
            guard observed.status == .failed else { return }
            DispatchQueue.main.async {
                // CDN en panne : on retente ce verset via le miroir, sinon on passe au suivant
                if allowMirror, let mirror = AudioMirror.mirrorURL(for: url) {
                    self?.startItem(url: mirror, allowMirror: false)
                } else {
                    self?.playNextInQueue()
                }
            }
        }
        player?.play()
    }

    func stopAudio() {
        removeEndObserver()
        player?.pause()
        player = nil
        playQueue = []
        playingKey = nil
    }

    private func removeEndObserver() {
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
            self.endObserver = nil
        }
        statusObservation?.invalidate()
        statusObservation = nil
    }
}
