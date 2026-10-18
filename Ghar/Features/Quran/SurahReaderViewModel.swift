import Foundation
import SwiftData

@Observable
final class SurahReaderViewModel {
    private let service = QuranService.shared
    let audioPlayer = AudioPlayerManager.shared
    let settings = QuranSettingsManager.shared
    private let khatamVM = KhatamViewModel.shared
    private var trackedAyahs: Set<Int> = []

    let surah: Surah
    var ayahs: [AyahViewData] = []
    var isLoading = false
    var errorMessage: String?
    var isAutoPlaying = false
    var bookmarkedAyahNumbers: Set<Int> = []
    var isHifzModeActive = false
    var revealedAyahs: Set<Int> = []

    var availableReciters: [QuranEdition] = []
    var availableTranslations: [QuranEdition] = []
    var isSurahCached: Bool = false
    var isDownloading: Bool = false
    var downloadProgress: Double = 0.0

    private var modelContext: ModelContext?

    init(surah: Surah) {
        self.surah = surah
        audioPlayer.onFinished = { [weak self] in
            self?.playNextAyah()
        }
        audioPlayer.onAyahCompleted = { [weak self] completedIndex in
            guard let self else { return }
            self.recordAyahRead(at: completedIndex)
            if self.isHifzModeActive {
                self.revealedAyahs.insert(completedIndex)
            }
        }
    }

    func configure(modelContext: ModelContext) {
        self.modelContext = modelContext
        loadBookmarks()
    }

    var isPositionRestored = false

    var savedReadingAyah: Int? {
        let defaults = UserDefaults.standard
        guard defaults.integer(forKey: AppConstants.Keys.Quran.lastReadSurah) == surah.number else { return nil }
        let ayah = defaults.integer(forKey: AppConstants.Keys.Quran.lastReadAyah)
        return ayah > 1 ? ayah : nil
    }

    func ayahDidAppear(_ number: Int) {
        guard isPositionRestored else { return }
        let defaults = UserDefaults.standard
        defaults.set(surah.number, forKey: AppConstants.Keys.Quran.lastReadSurah)
        defaults.set(surah.englishName, forKey: AppConstants.Keys.Quran.lastReadSurahName)
        defaults.set(number, forKey: AppConstants.Keys.Quran.lastReadAyah)
        recordAyahRead(at: number - 1)
    }

    func loadSurahDetail() {
        isLoading = true
        errorMessage = nil

        Task { @MainActor in
            do {
                ayahs = try await service.fetchSurahDetails(
                    surahNumber: surah.number,
                    translationId: settings.selectedTranslation,
                    reciterId: settings.selectedReciter,
                    useTajweed: settings.enableTajweed
                )
            } catch {
                if let cached = service.loadCachedSurah(surahNumber: surah.number) {
                    ayahs = cached
                } else {
                    errorMessage = error.localizedDescription
                }
            }
            isLoading = false
            isSurahCached = service.isSurahCached(surahNumber: surah.number)
        }
    }

    func downloadSurah() {
        isDownloading = true
        downloadProgress = 0.0
        Task { @MainActor in
            do {
                try await service.downloadAndSaveSurah(
                    surahNumber: surah.number,
                    translationId: settings.selectedTranslation,
                    reciterId: settings.selectedReciter,
                    useTajweed: settings.enableTajweed,
                    progressHandler: { progress in
                        Task { @MainActor in
                            self.downloadProgress = progress
                        }
                    }
                )
                isSurahCached = true
            } catch {}
            isDownloading = false
            downloadProgress = 0.0
        }
    }
    
    func deleteSurah() {
        service.deleteCachedSurah(surahNumber: surah.number)
        isSurahCached = false
    }

    @MainActor
    func shareAyah(_ ayah: AyahViewData) {
        let template = AyahShareTemplate(
            arabicText: ayah.arabicText,
            translationText: ayah.translationText,
            surahName: surah.englishName,
            ayahNumber: ayah.numberInSurah
        )
        if let image = ImageRendererService.render(template) {
            ImageRendererService.shareBranded(image: image)
        }
    }

    func reloadAfterSettingsChange() {
        stopPlayback()
        ayahs = []
        loadSurahDetail()
    }

    func loadEditions() {
        Task { @MainActor in
            do {
                async let reciters = service.fetchAvailableEditions(format: "audio", type: "versebyverse")
                async let translations = service.fetchAvailableEditions(format: "text", type: "translation")
                availableReciters = try await reciters
                availableTranslations = try await translations
            } catch {}
        }
    }

    func toggleAyah(at index: Int) {
        guard index < ayahs.count else { return }
        let ayah = ayahs[index]
        guard let url = resolveAudioURL(for: ayah) else { return }
        isAutoPlaying = false
        audioPlayer.currentSurahName = surah.englishName
        audioPlayer.currentSurahNumber = surah.number
        audioPlayer.togglePlayPause(url: url, ayahIndex: index)
    }

    func playAll(from index: Int) {
        guard index < ayahs.count else { return }
        let entries: [(url: URL, index: Int)] = ayahs.enumerated().compactMap { i, ayah in
            guard let url = resolveAudioURL(for: ayah) else { return nil }
            return (url: url, index: i)
        }
        isAutoPlaying = true
        audioPlayer.currentSurahName = surah.englishName
        audioPlayer.currentSurahNumber = surah.number
        audioPlayer.loadPlaylist(urls: entries, startAt: index)
    }

    func pause() {
        audioPlayer.pause()
    }

    func stopPlayback() {
        isAutoPlaying = false
        audioPlayer.stop()
    }

    func playPrevious() {
        guard let current = audioPlayer.currentAyahIndex, current > 0 else { return }
        let prevIndex = current - 1
        let ayah = ayahs[prevIndex]
        guard let url = resolveAudioURL(for: ayah) else { return }
        audioPlayer.play(url: url, ayahIndex: prevIndex)
    }

    func playNext() {
        guard let current = audioPlayer.currentAyahIndex else { return }
        let nextIndex = current + 1
        guard nextIndex < ayahs.count else {
            isAutoPlaying = false
            return
        }
        let ayah = ayahs[nextIndex]
        guard let url = resolveAudioURL(for: ayah) else { return }
        audioPlayer.play(url: url, ayahIndex: nextIndex)
    }

    func toggleBookmark(for ayah: AyahViewData) {
        guard let ctx = modelContext else { return }
        let identifier = "\(surah.number)-\(ayah.numberInSurah)"

        if bookmarkedAyahNumbers.contains(ayah.numberInSurah) {
            let descriptor = FetchDescriptor<BookmarkedAyah>(
                predicate: #Predicate { $0.identifier == identifier }
            )
            if let existing = try? ctx.fetch(descriptor).first {
                ctx.delete(existing)
                try? ctx.save()
            }
            bookmarkedAyahNumbers.remove(ayah.numberInSurah)
        } else {
            let bookmark = BookmarkedAyah(
                surahNumber: surah.number,
                ayahNumber: ayah.numberInSurah,
                surahName: surah.englishName,
                arabicText: ayah.arabicText,
                translation: ayah.translationText
            )
            ctx.insert(bookmark)
            try? ctx.save()
            bookmarkedAyahNumbers.insert(ayah.numberInSurah)
        }
    }

    func isBookmarked(_ ayah: AyahViewData) -> Bool {
        bookmarkedAyahNumbers.contains(ayah.numberInSurah)
    }

    func toggleHifzMode() {
        isHifzModeActive.toggle()
        if isHifzModeActive {
            audioPlayer.repeatMode = .three
            revealedAyahs.removeAll()
        } else {
            audioPlayer.repeatMode = .once
            revealedAyahs.removeAll()
        }
    }

    func toggleReveal(at index: Int) {
        if revealedAyahs.contains(index) {
            revealedAyahs.remove(index)
        } else {
            revealedAyahs.insert(index)
        }
    }

    func isRevealed(at index: Int) -> Bool {
        revealedAyahs.contains(index)
    }

    func cycleRepeatMode() {
        audioPlayer.cycleRepeatMode()
    }

    func recordAyahRead(at index: Int) {
        guard !trackedAyahs.contains(index) else { return }
        trackedAyahs.insert(index)
        khatamVM.addAyahsRead(1)
    }

    private func loadBookmarks() {
        guard let ctx = modelContext else { return }
        let surahNum = surah.number
        let descriptor = FetchDescriptor<BookmarkedAyah>(
            predicate: #Predicate { $0.surahNumber == surahNum }
        )
        if let bookmarks = try? ctx.fetch(descriptor) {
            bookmarkedAyahNumbers = Set(bookmarks.map(\.ayahNumber))
        }
    }

    private func playNextAyah() {
        guard isAutoPlaying,
              let current = audioPlayer.currentAyahIndex else {
            isAutoPlaying = false
            return
        }

        let nextIndex = current + 1
        if nextIndex < ayahs.count {
            let ayah = ayahs[nextIndex]
            if let url = resolveAudioURL(for: ayah) {
                audioPlayer.play(url: url, ayahIndex: nextIndex)
            } else {
                isAutoPlaying = false
            }
        } else {
            isAutoPlaying = false
        }
    }
    
    private func resolveAudioURL(for ayah: AyahViewData) -> URL? {
        let localURL = service.audioFileURL(for: surah.number, ayahNumber: ayah.numberInSurah)
        if FileManager.default.fileExists(atPath: localURL.path) {
            return localURL
        }
        if !ayah.audioUrl.isEmpty, let url = URL(string: ayah.audioUrl) {
            return url
        }
        return nil
    }
}
