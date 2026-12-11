import SwiftUI

/// Settings: review and change the language, distance unit and emergency contact.
/// Each change is confirmed aloud; nothing is saved until the user presses Save settings.
struct SetupView: View {
    @EnvironmentObject private var model: DemoModel
    let step: SetupFlow.Step

    var body: some View {
        switch step {
        case .review: review
        case .language: language
        case .units: units
        case .contact: SetupContactView()
        }
    }

    private var review: some View {
        TheiaScreen(
            title: "Settings",
            subtitle: "Saved on this device only",
            cardLabel: "Your settings",
            headline: "",
            detail: "",
            cardContent: AnyView(SettingsSummary(settings: model.setupDraft)),
            actions: [
                TheiaAction(title: "Save settings") { model.setupSave() },
                TheiaAction(title: "Change language") { model.setupEdit(.language) },
                TheiaAction(title: "Change distances") { model.setupEdit(.units) },
                TheiaAction(title: "Change emergency contact") { model.setupEdit(.contact) },
                TheiaAction(title: "Close settings") { model.setupCancel() },
            ],
            audio: .speaking(hint: "Say save, or a setting to change."),
            onRepeat: { model.repeatSetupPrompt() },
            onEmergency: { model.openEmergencyHelp() }
        )
    }

    private var language: some View {
        TheiaScreen(
            title: "Language",
            subtitle: "Settings",
            cardLabel: "Spoken language",
            headline: "Which language?",
            detail: "Sets Theia's voice. Current: \(model.setupDraft.language.label).",
            actions: AppLanguage.allCases.map { language in
                TheiaAction(title: language.label) { model.setupLanguage(language) }
            },
            audio: .speaking(hint: "Say a language."),
            onRepeat: { model.repeatSetupPrompt() },
            onEmergency: { model.openEmergencyHelp() }
        )
    }

    private var units: some View {
        TheiaScreen(
            title: "Distances",
            subtitle: "Settings",
            cardLabel: "Units",
            headline: "How should Theia give distances?",
            detail: "For example: \"Walk \(model.setupDraft.units.phrase(steps: 12)). Then turn left.\"",
            actions: DistanceUnit.allCases.map { unit in
                TheiaAction(title: unit.label) { model.setupUnits(unit) }
            },
            audio: .speaking(hint: "Say steps, feet or meters."),
            onRepeat: { model.repeatSetupPrompt() },
            onEmergency: { model.openEmergencyHelp() }
        )
    }
}

/// The settings as a readable list, used on the review.
struct SettingsSummary: View {
    let settings: UserSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            row("Language", settings.language.label)
            row("Distances", settings.units.label)
            row("Emergency contact", settings.contact.map { "\($0.name), \($0.phone)" } ?? "Not set")
            Text("Saved on this device only. Never sent to a server.")
                .font(.footnote)
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.subheadline.weight(.heavy))
            Text(value).font(.title3.weight(.semibold))
        }
        .accessibilityElement(children: .combine)
    }
}

/// Emergency contact entry. Each field is labelled for VoiceOver.
struct SetupContactView: View {
    @EnvironmentObject private var model: DemoModel
    @State private var name = ""
    @State private var phone = ""

    var body: some View {
        TheiaScreen(
            title: "Emergency contact",
            subtitle: "Settings",
            cardLabel: "Who should the Phone app open with?",
            headline: "",
            detail: "Theia opens the Phone app with this contact. You complete the call.",
            cardContent: AnyView(fields),
            actions: [
                TheiaAction(title: "Save contact") { model.setupContact(name: name, phone: phone) },
                TheiaAction(title: "Remove contact") { model.setupClearContact() },
            ],
            audio: .speaking(hint: "Type a name and a phone number."),
            onRepeat: { model.repeatSetupPrompt() },
            onEmergency: { model.openEmergencyHelp() }
        )
        .onAppear {
            name = model.setupDraft.contact?.name ?? ""
            phone = model.setupDraft.contact?.phone ?? ""
        }
    }

    private var fields: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Contact name", text: $name)
                .textContentType(.name)
                .textFieldStyle(.roundedBorder)
                .font(.title3)
                .accessibilityLabel("Contact name")
            TextField("Phone number", text: $phone)
                .textContentType(.telephoneNumber)
                .keyboardType(.phonePad)
                .textFieldStyle(.roundedBorder)
                .font(.title3)
                .accessibilityLabel("Phone number")
            Button("Fill in demo contact (simulated)") {
                name = "Sam Rivera"
                phone = "555-0100"
            }
            .buttonStyle(TheiaButtonStyle())
        }
    }
}
