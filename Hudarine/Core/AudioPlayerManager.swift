import Foundation
import AVFoundation
import MediaPlayer
import SwiftUI

enum RepeatMode: CaseIterable {
    case once
    case three
    case five
    case infinite

    var limit: Int? {
        switch self {
        case .once: return 1
        case .three: return 3
        case .five: return 5
        case .infinite: return nil
        }
    }

    var label: String {
        switch self {
        case .once: return "1×"
        case .three: return "3×"
        case .five: return "5×"
        case .infinite: return "∞"
        }
    }

    var next: RepeatMode {
        let all = RepeatMode.allCases
        guard let idx = all.firstIndex(of: self) else { return .once }
        return all[(idx + 1) % all.count]
    }
}

@Observable
final class AudioPlayerManager: NSObject {
    static let shared = AudioPlayerManager()

    override private init() {
        super.init()
        setupAudioSession()
        setupRemoteTransportControls()
        setupInterruptions()
    }

    var isPlaying = false
    var currentTime: TimeInterval = 0
    var duration: TimeInterval = 0
    var progress: Double = 0.0
    var currentAyahIndex: Int?
    var repeatMode: RepeatMode = .once
    var currentRepeatCount: Int = 0
    var currentSurahName: String = ""
    var currentSurahNumber: Int = 0

    private var player: AVPlayer?
    private var playerItem: AVPlayerItem?
    private var endObserver: Any?
    private var timer: Timer?
    private var lastPlayedURL: URL?
    private var cachedArtwork: MPMediaItemArtwork?
    var playlist: [(url: URL, index: Int)] = []
    var isAutoPlaying: Bool = false

    var onFinished: (() -> Void)?

    var onAyahCompleted: ((Int) -> Void)?

    func play(url: URL, ayahIndex: Int) {
        let isSameAyah = currentAyahIndex == ayahIndex
        stopInternal()
        currentAyahIndex = ayahIndex
        lastPlayedURL = url
        if !isSameAyah {
            currentRepeatCount = 0
        }

        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {}

        playerItem = AVPlayerItem(url: url)
        player = AVPlayer(playerItem: playerItem)

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: playerItem,
            queue: .main
        ) { [weak self] _ in
            self?.handleTrackEnd()
        }

        player?.play()
        isPlaying = true
        currentRepeatCount += 1
        startTimer()
        updateNowPlaying()
    }

    func togglePlayPause(url: URL, ayahIndex: Int) {
        if isPlaying && currentAyahIndex == ayahIndex {
            pause()
        } else if !isPlaying && currentAyahIndex == ayahIndex {
            resume()
        } else {
            play(url: url, ayahIndex: ayahIndex)
        }
    }

    func pause() {
        player?.pause()
        isPlaying = false
        stopTimer()
        updateNowPlaying()
    }

    func resume() {
        player?.play()
        isPlaying = true
        startTimer()
        updateNowPlaying()
    }

    func stop() {
        stopInternal()
        isAutoPlaying = false
        playlist = []
        currentSurahName = ""
        currentSurahNumber = 0
        clearNowPlaying()
    }

    private func stopInternal() {
        player?.pause()
        player = nil
        if let obs = endObserver {
            NotificationCenter.default.removeObserver(obs)
            endObserver = nil
        }
        playerItem = nil
        isPlaying = false
        currentTime = 0
        duration = 0
        progress = 0.0
        currentAyahIndex = nil
        currentRepeatCount = 0
        lastPlayedURL = nil
        stopTimer()
    }

    func loadPlaylist(urls: [(url: URL, index: Int)], startAt ayahIndex: Int) {
        playlist = urls
        isAutoPlaying = true
        guard let entry = urls.first(where: { $0.index == ayahIndex }) else { return }
        play(url: entry.url, ayahIndex: entry.index)
    }

    func cycleRepeatMode() {
        repeatMode = repeatMode.next
        currentRepeatCount = 0
    }

    private func handleTrackEnd() {
        isPlaying = false
        progress = 0.0
        currentTime = 0
        stopTimer()

        if let limit = repeatMode.limit {
            if currentRepeatCount < limit, let url = lastPlayedURL, let idx = currentAyahIndex {
                replayCurrentAyah(url: url, ayahIndex: idx)
                return
            }
        } else {
            if let url = lastPlayedURL, let idx = currentAyahIndex {
                replayCurrentAyah(url: url, ayahIndex: idx)
                return
            }
        }

        currentRepeatCount = 0

        if let completedIdx = currentAyahIndex {
            onAyahCompleted?(completedIdx)
        }

        if isAutoPlaying, let currentIdx = currentAyahIndex {
            let nextPlaylistIdx = playlist.firstIndex(where: { $0.index == currentIdx }).map { $0 + 1 }
            if let nextIdx = nextPlaylistIdx, nextIdx < playlist.count {
                let next = playlist[nextIdx]
                play(url: next.url, ayahIndex: next.index)
                return
            } else {
                isAutoPlaying = false
            }
        }

        onFinished?()
    }

    private func replayCurrentAyah(url: URL, ayahIndex: Int) {
        if let obs = endObserver {
            NotificationCenter.default.removeObserver(obs)
            endObserver = nil
        }
        player?.pause()
        player = nil
        playerItem = nil

        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {}

        playerItem = AVPlayerItem(url: url)
        player = AVPlayer(playerItem: playerItem)

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: playerItem,
            queue: .main
        ) { [weak self] _ in
            self?.handleTrackEnd()
        }

        player?.play()
        isPlaying = true
        currentRepeatCount += 1
        startTimer()
    }

    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self,
                  let item = self.playerItem,
                  item.duration.seconds.isFinite,
                  item.duration.seconds > 0 else { return }
            let current = item.currentTime().seconds
            let total = item.duration.seconds
            Task { @MainActor in
                self.currentTime = current
                self.duration = total
                self.progress = current / total
            }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {}
    }

    private func setupInterruptions() {
        NotificationCenter.default.addObserver(self, selector: #selector(handleInterruption), name: AVAudioSession.interruptionNotification, object: AVAudioSession.sharedInstance())
    }

    @objc private func handleInterruption(notification: Notification) {
        guard let userInfo = notification.userInfo,
              let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeValue) else { return }

        if type == .began {
            pause()
        } else if type == .ended {
            guard let optionsValue = userInfo[AVAudioSessionInterruptionOptionKey] as? UInt else { return }
            let options = AVAudioSession.InterruptionOptions(rawValue: optionsValue)
            if options.contains(.shouldResume) {
                resume()
            }
        }
    }

    private func setupRemoteTransportControls() {
        let commandCenter = MPRemoteCommandCenter.shared()

        commandCenter.playCommand.addTarget { [weak self] _ in
            guard let self = self else { return .commandFailed }
            if !self.isPlaying {
                self.resume()
                return .success
            }
            return .commandFailed
        }

        commandCenter.pauseCommand.addTarget { [weak self] _ in
            guard let self = self else { return .commandFailed }
            if self.isPlaying {
                self.pause()
                return .success
            }
            return .commandFailed
        }

        commandCenter.nextTrackCommand.addTarget { [weak self] _ in
            guard let self = self else { return .commandFailed }
            if self.isAutoPlaying, let currentIdx = self.currentAyahIndex,
               let nextPlaylistIdx = self.playlist.firstIndex(where: { $0.index == currentIdx }).map({ $0 + 1 }),
               nextPlaylistIdx < self.playlist.count {
                let next = self.playlist[nextPlaylistIdx]
                self.play(url: next.url, ayahIndex: next.index)
                return .success
            }
            return .commandFailed
        }

        commandCenter.previousTrackCommand.addTarget { [weak self] _ in
            guard let self = self else { return .commandFailed }
            if self.isAutoPlaying, let currentIdx = self.currentAyahIndex,
               let prevPlaylistIdx = self.playlist.firstIndex(where: { $0.index == currentIdx }).map({ $0 - 1 }),
               prevPlaylistIdx >= 0 {
                let prev = self.playlist[prevPlaylistIdx]
                self.play(url: prev.url, ayahIndex: prev.index)
                return .success
            }
            return .commandFailed
        }
    }

    private func updateNowPlaying() {
        var nowPlayingInfo = MPNowPlayingInfoCenter.default().nowPlayingInfo ?? [String: Any]()

        if !currentSurahName.isEmpty {
            nowPlayingInfo[MPMediaItemPropertyTitle] = "\(currentSurahName) - Ayah \(currentAyahIndex ?? 0)"
        } else {
            nowPlayingInfo[MPMediaItemPropertyTitle] = "Ayah \(currentAyahIndex ?? 0)"
        }
        
        let reciter = QuranSettingsManager.shared.selectedReciter
        nowPlayingInfo[MPMediaItemPropertyArtist] = String(reciter.split(separator: ".").last ?? "Quran").capitalized

        if let item = playerItem {
            let duration = item.duration.seconds
            if duration.isFinite && duration > 0 {
                nowPlayingInfo[MPMediaItemPropertyPlaybackDuration] = duration
                nowPlayingInfo[MPNowPlayingInfoPropertyElapsedPlaybackTime] = item.currentTime().seconds
            }
        }

        nowPlayingInfo[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0

        if cachedArtwork == nil {
            if Thread.isMainThread {
                let view = HudaIconView(style: .dark, isLogoOnly: true, customColor: Theme.Colors.primary)
                    .frame(width: 512, height: 512)
                    .background(Color.black)
                let renderer = ImageRenderer(content: view)
                if let image = renderer.uiImage {
                    self.cachedArtwork = MPMediaItemArtwork(boundsSize: image.size) { _ in return image }
                }
            } else {
                DispatchQueue.main.sync {
                    let view = HudaIconView(style: .dark, isLogoOnly: true, customColor: Theme.Colors.primary)
                        .frame(width: 512, height: 512)
                        .background(Color.black)
                    let renderer = ImageRenderer(content: view)
                    if let image = renderer.uiImage {
                        self.cachedArtwork = MPMediaItemArtwork(boundsSize: image.size) { _ in return image }
                    }
                }
            }
        }
        if let artwork = cachedArtwork {
            nowPlayingInfo[MPMediaItemPropertyArtwork] = artwork
        }

        MPNowPlayingInfoCenter.default().nowPlayingInfo = nowPlayingInfo
    }

    private func clearNowPlaying() {
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    deinit {
        stop()
    }
}
