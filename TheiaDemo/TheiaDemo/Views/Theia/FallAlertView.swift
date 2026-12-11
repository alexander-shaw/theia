import SwiftUI

/// Shown during the fall alert countdown (FR-13, FR-14).
struct FallAlertView: View {
    @EnvironmentObject private var model: DemoModel

    var body: some View {
        TheiaScreen(
            title: "Fall detected",
            subtitle: "Simulated fall",
            tone: .alert,
            cardLabel: "Are you okay?",
            headline: "Opening Phone in \(model.fallSecondsLeft) seconds",
            detail: "Say or tap I'm okay to cancel. Theia opens the Phone app; you complete the call.",
            actions: [
                TheiaAction(title: "I'm okay") { model.imOkay() },
                TheiaAction(title: "Call for help now") { model.callForHelp() },
            ],
            audio: .speaking(hint: "Say I'm okay to cancel."),
            onRepeat: { model.say("Opening the phone in \(model.fallSecondsLeft) seconds unless you say I'm okay.") },
            onEmergency: { model.openEmergencyHelp() }
        )
    }
}
