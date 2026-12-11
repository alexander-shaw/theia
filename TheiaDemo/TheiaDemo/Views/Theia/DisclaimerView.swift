import SwiftUI

/// Prototype, privacy, HIPAA and medical disclaimer: shown on first launch and from Home.
struct DisclaimerView: View {
    @EnvironmentObject private var model: DemoModel

    var body: some View {
        TheiaScreen(
            title: Disclaimer.title,
            subtitle: "Privacy and safety",
            tone: .caution,
            cardLabel: "Please read",
            headline: "",
            detail: "",
            cardContent: AnyView(statements),
            actions: [
                TheiaAction(title: "I understand") { model.acceptDisclaimer() },
            ],
            audio: .speaking(hint: "Say I understand to continue."),
            onRepeat: { model.say(Disclaimer.spoken) },
            onEmergency: { model.openEmergencyHelp() }
        )
    }

    private var statements: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Disclaimer.statements, id: \.self) { statement in
                Label(statement, systemImage: "checkmark.shield")
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
