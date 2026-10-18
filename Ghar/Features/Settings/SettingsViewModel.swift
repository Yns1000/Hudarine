import SwiftUI
import MessageUI
import AVFoundation

@Observable
final class SettingsViewModel {
    var pushNotificationsEnabled: Bool {
        get { AppGroup.shared.bool(forKey: AppConstants.Keys.pushNotificationsEnabled) }
        set { AppGroup.shared.set(newValue, forKey: AppConstants.Keys.pushNotificationsEnabled) }
    }

    var fastingRemindersEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: AppConstants.Keys.fastingRemindersEnabled) }
        set { UserDefaults.standard.set(newValue, forKey: AppConstants.Keys.fastingRemindersEnabled) }
    }

    var isDarkModeForced: Bool {
        get { UserDefaults.standard.bool(forKey: AppConstants.Keys.isDarkModeForced) }
        set { UserDefaults.standard.set(newValue, forKey: AppConstants.Keys.isDarkModeForced) }
    }

    var selectedAdhan: AdhanSound {
        get {
            let raw = UserDefaults.standard.string(forKey: "selectedAdhanSound") ?? AdhanSound.defaultSound.rawValue
            return AdhanSound(rawValue: raw) ?? .defaultSound
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: "selectedAdhanSound")
        }
    }

    var selectedFajrAdhan: FajrAdhanSound {
        get {
            let raw = UserDefaults.standard.string(forKey: "selectedFajrAdhanSound") ?? FajrAdhanSound.sameAsRegular.rawValue
            return FajrAdhanSound(rawValue: raw) ?? .sameAsRegular
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: "selectedFajrAdhanSound")
        }
    }

    var isAdhanPreviewPlaying = false
    var isFajrPreviewPlaying = false
    private var audioPlayer: AVAudioPlayer?

    var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "Version \(version) (\(build))"
    }

    func previewAdhan(sound: AdhanSound) {
        stopPreview()
        guard sound.isCustom else { return }
        let name = sound.rawValue.replacingOccurrences(of: ".mp3", with: "")
        guard let url = Bundle.main.url(forResource: name, withExtension: "mp3") else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.prepareToPlay()
            if sound.previewLeadIn > 0 {
                audioPlayer?.currentTime = sound.previewLeadIn
            }
            audioPlayer?.play()
            isAdhanPreviewPlaying = true
        } catch {
            isAdhanPreviewPlaying = false
        }
    }

    func previewFajrAdhan() {
        stopPreview()
        guard let url = Bundle.main.url(forResource: "f1", withExtension: "mp3") else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.play()
            isFajrPreviewPlaying = true
        } catch {
            isFajrPreviewPlaying = false
        }
    }

    func stopPreview() {
        audioPlayer?.stop()
        audioPlayer = nil
        isAdhanPreviewPlaying = false
        isFajrPreviewPlaying = false
    }

    func openMailApp() {
        let email = "younes.bgrt@icloud.com"
        let subject = "Ghar Support Request"
        if let encodedSubject = subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
           let url = URL(string: "mailto:\(email)?subject=\(encodedSubject)") {
            if UIApplication.shared.canOpenURL(url) {
                UIApplication.shared.open(url)
            }
        }
    }

    func openAppStoreReview() {
        let urlString = "itms-apps://itunes.apple.com"
        if let url = URL(string: urlString), UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        }
    }

    func openPrivacyPolicy() {
        if let url = URL(string: "https://ghar.com/privacy") {
            UIApplication.shared.open(url)
        }
    }
}
