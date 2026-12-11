import SwiftUI

/// Emergency help screen (scenario 2): one tap to call for help. The call is simulated (NFR-05).
struct EmergencyHelpView: View {
    @EnvironmentObject private var model: DemoModel

    var body: some View {
        TheiaScreen(
            title: "Emergency help",
            subtitle: "Help is one tap away",
            tone: .alert,
            cardLabel: "Need help?",
            headline: "Call for help?",
            detail: "Theia opens the Phone app with \(model.settings.contact?.name ?? "no contact set"). You complete the call. (Simulated: no real call is placed.)",
            actions: [
                TheiaAction(title: "Call for help") { model.callForHelp() },
                TheiaAction(title: "Go back") { model.closeEmergency() },
            ],
            audio: .speaking(hint: "Say a button name."),
            onRepeat: { model.say("Call for help?") },
            onEmergency: { model.openEmergencyHelp() }
        )
    }
}
