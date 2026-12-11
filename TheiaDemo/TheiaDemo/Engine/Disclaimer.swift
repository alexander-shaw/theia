import Foundation

/// The prototype, privacy, HIPAA and medical disclaimer (Phase II Specification, section II; WRS 2.1.7, 2.3.9).
/// Shown on first launch and reachable from Home at any time.
enum Disclaimer {
    static let title = "Before you start"

    /// Each statement is shown as its own paragraph.
    static let statements: [String] = [
        "Theia is an educational prototype made for a university course. It is not a finished product.",
        "Theia is not a medical device. It does not diagnose, treat or monitor any medical condition.",
        "Theia is not a HIPAA-covered entity or healthcare service and does not claim HIPAA compliance.",
        "Theia cannot guarantee that a fall is detected or that an emergency call connects. It only opens the Phone app; you complete the call.",
        "Your location, settings and emergency contact stay on this device. Theia has no server and sends none of them anywhere.",
        "When you speak a command, Apple's speech recognition may process your voice, on the device or on Apple's servers, under Apple's privacy policy.",
        "In this prototype, location, obstacles, falls and calls are simulated. Keep using your cane, guide dog and your own judgment.",
    ]

    /// The shorter version read aloud, so the user hears every key point without a long recording.
    static let spoken = "Before you start. Theia is an educational prototype, not a medical device, and not a HIPAA-covered service. "
        + "It cannot guarantee that a fall is detected or that a call connects; it only opens the Phone app and you complete the call. "
        + "Your location and settings stay on this device; spoken commands may be processed by Apple's speech recognition. "
        + "Say I understand to continue."
}
