import Foundation

/// How spoken directions give distances. One walking step is one grid cell of 0.75 m.
enum DistanceUnit: String, CaseIterable, Codable, Sendable {
    case steps, feet, meters

    static let metersPerStep = 0.75
    static let feetPerMeter = 3.28084

    var label: String {
        switch self {
        case .steps: return "Steps"
        case .feet: return "Feet"
        case .meters: return "Meters"
        }
    }

    /// "12 steps", "30 feet", "9 meters". Never rounds a real distance down to zero.
    func phrase(steps: Int) -> String {
        switch self {
        case .steps:
            return steps == 1 ? "1 step" : "\(steps) steps"
        case .feet:
            let feet = max(1, Int((Double(steps) * Self.metersPerStep * Self.feetPerMeter).rounded()))
            return feet == 1 ? "1 foot" : "\(feet) feet"
        case .meters:
            let meters = max(1, Int((Double(steps) * Self.metersPerStep).rounded()))
            return meters == 1 ? "1 meter" : "\(meters) meters"
        }
    }
}

/// Spoken language. The prototype speaks English only; the choice sets the voice and the speech-recognition accent.
enum AppLanguage: String, CaseIterable, Codable, Sendable {
    case englishUS = "en-US"
    case englishUK = "en-GB"

    var label: String {
        switch self {
        case .englishUS: return "English (US)"
        case .englishUK: return "English (UK)"
        }
    }
}

struct EmergencyContact: Codable, Equatable, Sendable {
    var name: String
    var phone: String

    /// A contact needs a name and a phone number with at least three digits.
    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && phone.filter(\.isNumber).count >= 3
    }
}

/// The user's preferences. Stored on this device only and never sent anywhere (NFR-04, NFR-10).
struct UserSettings: Codable, Equatable, Sendable {
    /// The user has heard or read the prototype, privacy and HIPAA disclaimer (FR-17).
    var disclaimerAccepted = false
    /// First-time setup has been finished at least once (FR-16).
    var setupComplete = false
    /// The user agreed that a caretaker helped with setup. Recorded so the user can see it on review.
    var caretakerAssisted = false
    var language: AppLanguage = .englishUS
    var units: DistanceUnit = .steps
    var contact: EmergencyContact?
    /// Use the motion sensors to start the fall alert (FR-21). Falls can still be simulated.
    var motionFallDetection = true
    /// Vibrate on turns, arrival, obstacles, signal loss and the fall alert (FR-22).
    var haptics = true

    /// Settings for a fresh install: nothing accepted, nothing set up.
    static let firstRun = UserSettings()

    /// Settings with the first-run screens already done, used by the unit tests and the presenter's shortcuts.
    static let configured = UserSettings(
        disclaimerAccepted: true,
        setupComplete: true,
        caretakerAssisted: false,
        language: .englishUS,
        units: .steps,
        contact: EmergencyContact(name: "Sam Rivera", phone: "555-0100")
    )
}

/// Where settings are kept. Only on-device stores exist: there is no network code (NFR-04, NFR-10).
protocol SettingsStore: AnyObject {
    func load() -> UserSettings?
    func save(_ settings: UserSettings)
    func erase()
}

/// Keeps settings in memory only (tests, previews).
final class InMemorySettingsStore: SettingsStore {
    private(set) var saved: UserSettings?
    private(set) var saveCount = 0

    init(_ initial: UserSettings? = nil) {
        saved = initial
    }

    func load() -> UserSettings? { saved }

    func save(_ settings: UserSettings) {
        saved = settings
        saveCount += 1
    }

    func erase() { saved = nil }
}

/// Keeps settings as JSON in this device's UserDefaults. Nothing leaves the device.
final class DeviceSettingsStore: SettingsStore {
    private let defaults: UserDefaults
    private let key: String

    init(defaults: UserDefaults = .standard, key: String = "theia.userSettings") {
        self.defaults = defaults
        self.key = key
    }

    func load() -> UserSettings? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(UserSettings.self, from: data)
    }

    func save(_ settings: UserSettings) {
        if let data = try? JSONEncoder().encode(settings) {
            defaults.set(data, forKey: key)
        }
    }

    func erase() {
        defaults.removeObject(forKey: key)
    }
}
