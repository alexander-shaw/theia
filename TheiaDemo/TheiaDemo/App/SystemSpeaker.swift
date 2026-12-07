import AVFoundation
import UIKit

/// Speaks with the best installed English voice. When VoiceOver is running the text is announced through
/// VoiceOver instead, so the user never hears the same line twice.
final class SystemSpeaker: Speaker {
    private let synthesizer = AVSpeechSynthesizer()
    private let voice: AVSpeechSynthesisVoice?

    init() {
        Self.configurePlayback()
        voice = Self.bestVoice()
    }

    /// Spoken-audio playback that plays even with the ring switch silenced and lowers other audio while speaking.
    /// Also called after listening, so speech is not left quiet in the microphone's recording mode.
    static func configurePlayback() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)
    }

    /// An enhanced or premium US English voice when one is installed, otherwise the system default.
    private static func bestVoice() -> AVSpeechSynthesisVoice? {
        let better = AVSpeechSynthesisVoice.speechVoices().filter {
            $0.language == "en-US" && $0.quality != .default
        }
        if let best = better.max(by: { $0.quality.rawValue < $1.quality.rawValue }) {
            return best
        }
        return AVSpeechSynthesisVoice(language: "en-US")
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
