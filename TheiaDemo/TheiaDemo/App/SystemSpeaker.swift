import AVFoundation
import UIKit

/// Speaks with the best installed voice for the user's language. When VoiceOver is running the text is announced through
/// VoiceOver instead, so the user never hears the same line twice.
final class SystemSpeaker: Speaker {
    private let synthesizer = AVSpeechSynthesizer()
    private let lock = NSLock()
    private var chosenVoice: AVSpeechSynthesisVoice?
    private var sessionReady = false
    private var language = "en-US"

    /// Looking through the installed voices can take a moment, so it happens in the background
    /// instead of delaying the app's first screen.
    init() {
        chooseVoice(for: "en-US")
    }

    /// Picks the voice for the user's language setting.
    func setLanguage(_ code: String) {
        lock.lock()
        let changed = code != language
        language = code
        lock.unlock()
        if changed { chooseVoice(for: code) }
    }

    var isSpeaking: Bool { synthesizer.isSpeaking }

    private func chooseVoice(for code: String) {
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let voice = Self.bestVoice(for: code)
            guard let self else { return }
            self.lock.lock()
            // A later language change wins over a slower, earlier lookup.
            if self.language == code { self.chosenVoice = voice }
            self.lock.unlock()
        }
    }

    private var voice: AVSpeechSynthesisVoice? {
        lock.lock()
        defer { lock.unlock() }
        return chosenVoice ?? AVSpeechSynthesisVoice(language: language)
    }

    /// Spoken-audio playback that plays even with the ring switch silenced and lowers other audio while speaking.
    /// Also called after listening, so speech is not left quiet in the microphone's recording mode.
    static func configurePlayback() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)
    }

    /// An enhanced or premium voice for the language when one is installed, otherwise the system default.
    private static func bestVoice(for code: String) -> AVSpeechSynthesisVoice? {
        let better = AVSpeechSynthesisVoice.speechVoices().filter {
            $0.language == code && $0.quality != .default
        }
        if let best = better.max(by: { $0.quality.rawValue < $1.quality.rawValue }) {
            return best
        }
        return AVSpeechSynthesisVoice(language: code)
    }

    func speak(_ text: String) {
        // Speech is only requested from the main actor (DemoModel).
        let voiceOverRunning = MainActor.assumeIsolated { UIAccessibility.isVoiceOverRunning }
        if voiceOverRunning {
            MainActor.assumeIsolated {
                UIAccessibility.post(notification: .announcement, argument: text)
            }
            return
        }
        if !sessionReady {
            Self.configurePlayback()
            sessionReady = true
        }
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        utterance.postUtteranceDelay = 0.05
        synthesizer.speak(utterance)
    }

    func stopSpeaking() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}
