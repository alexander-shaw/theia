import AVFoundation
import UIKit

/// Speaks with the system voice. When VoiceOver is running the text is announced through VoiceOver instead,
/// so the user never hears the same line twice.
final class SystemSpeaker: Speaker {
    private let synthesizer = AVSpeechSynthesizer()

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
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        synthesizer.speak(utterance)
    }

    func stopSpeaking() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}
