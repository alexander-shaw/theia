import Foundation

/// The Settings screens: review the saved settings, change the language, distance unit or emergency
/// contact, and save. Each change is confirmed aloud; nothing is saved until the user presses Save.
/// Owns no UI and no timers, so it is unit-tested directly.
final class SetupFlow {
    enum Step: Equatable, CaseIterable {
        case review, language, units, contact
    }

    typealias Output = NavigationSession.Output

    private(set) var step: Step = .review
    private(set) var draft: UserSettings

    init(settings: UserSettings) {
        draft = settings
    }

    /// What Theia says when a step is shown. The contact's phone number is shown on screen but never
    /// spoken, so it cannot end up in the presenter's speech log (data minimization, NFR-10).
    var prompt: String {
        switch step {
        case .review:
            return "Settings. \(Self.summary(of: draft)) Say save, or choose a setting to change."
        case .language:
            return "Choose a language: \(AppLanguage.allCases.map(\.label).joined(separator: " or "))."
        case .units:
            return "How should I give distances? Steps, feet or meters."
        case .contact:
            return "Enter an emergency contact name and phone number. Theia opens the Phone app with this contact. You complete the call."
        }
    }

    /// A spoken summary of the settings, used on the review.
    static func summary(of settings: UserSettings) -> String {
        let contact = settings.contact.map { "Emergency contact: \($0.name)." } ?? "No emergency contact."
        return "Language: \(settings.language.label). Distances in \(settings.units.rawValue). \(contact)"
    }

    /// From the review: change one setting, then come back to the review.
    func edit(_ target: Step) -> [Output] {
        guard step == .review, target != .review else { return [] }
        step = target
        return [.speak(prompt)]
    }

    func chooseLanguage(_ language: AppLanguage) -> [Output] {
        guard step == .language else { return [] }
        draft.language = language
        return confirm(log: "Settings: language \(language.label)", text: "Language set to \(language.label).")
    }

    func chooseUnits(_ units: DistanceUnit) -> [Output] {
        guard step == .units else { return [] }
        draft.units = units
        return confirm(log: "Settings: distances in \(units.rawValue)", text: "Distances will be given in \(units.rawValue).")
    }

    func saveContact(name: String, phone: String) -> [Output] {
        guard step == .contact else { return [] }
        let contact = EmergencyContact(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            phone: phone.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        guard contact.isValid else {
            return [.speak("Please enter a name and a phone number for the emergency contact.")]
        }
        draft.contact = contact
        return confirm(log: "Settings: emergency contact entered", text: "Emergency contact set to \(contact.name).")
    }

    func clearContact() -> [Output] {
        guard step == .contact else { return [] }
        draft.contact = nil
        return confirm(
            log: "Settings: emergency contact removed",
            text: "No emergency contact set. The Phone app will open without a contact."
        )
    }

    /// From the review: the settings to save.
    func finish() -> UserSettings? {
        step == .review ? draft : nil
    }

    /// Confirms a change aloud and returns to the review. The confirmation and the review prompt are one
    /// spoken line, so the prompt does not cut the confirmation off.
    private func confirm(log: String, text: String) -> [Output] {
        step = .review
        return [.log(log), .speak("\(text) \(prompt)")]
    }
}
