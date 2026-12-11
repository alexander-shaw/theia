import Foundation

/// Something that can speak a line of text aloud. The real implementation lives in the app layer;
/// tests and previews use `RecordingSpeaker`.
protocol Speaker: AnyObject {
    func speak(_ text: String)
    func stopSpeaking()
    /// True while a line is being spoken, so the microphone can ignore Theia's own voice.
    var isSpeaking: Bool { get }
    /// BCP 47 language code for the voice, for example "en-US".
    func setLanguage(_ code: String)
}

extension Speaker {
    var isSpeaking: Bool { false }
    func setLanguage(_ code: String) {}
}

/// Remembers what it was asked to say instead of making any sound.
final class RecordingSpeaker: Speaker {
    private(set) var spoken: [String] = []
    private(set) var language = "en-US"

    func speak(_ text: String) {
        spoken.append(text)
    }

    func stopSpeaking() {}

    func setLanguage(_ code: String) {
        language = code
    }
}
