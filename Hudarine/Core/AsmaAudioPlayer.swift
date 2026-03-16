import Foundation
import AVFoundation

@Observable
final class AsmaAudioPlayer: NSObject, AVAudioPlayerDelegate {
    static let shared = AsmaAudioPlayer()

    var isPlaying = false
    var currentlyPlayingNumber: Int?

    private var audioPlayer: AVAudioPlayer?

    override private init() {
        super.init()
    }

    func play(fileName: String, number: Int) {
        stop()

        let name = fileName.replacingOccurrences(of: ".mp3", with: "")
        guard let url = Bundle.main.url(forResource: name, withExtension: "mp3") else { return }

        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.delegate = self
            audioPlayer?.play()
            isPlaying = true
            currentlyPlayingNumber = number
        } catch {
            isPlaying = false
            currentlyPlayingNumber = nil
        }
    }

    func stop() {
        audioPlayer?.stop()
        audioPlayer = nil
        isPlaying = false
        currentlyPlayingNumber = nil
    }

    func toggle(fileName: String, number: Int) {
        if isPlaying && currentlyPlayingNumber == number {
            stop()
        } else {
            play(fileName: fileName, number: number)
        }
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        isPlaying = false
        currentlyPlayingNumber = nil
    }
}
