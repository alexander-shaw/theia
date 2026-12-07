import Foundation

/// Something that can speak a line of text aloud. The real implementation lives in the app layer;
/// tests and previews use `RecordingSpeaker`.
protocol Speaker: AnyObject {
    func speak(_ text: String)
    func stopSpeaking()
}

/// Remembers what it was asked to say instead of making any sound.
final class RecordingSpeaker: Speaker {
    private(set) var spoken: [String] = []

    func speak(_ text: String) {
        spoken.append(text)
    }

    func stopSpeaking() {}
}
