import SwiftUI

/// Mock of the phone handoff. No call is placed (NFR-05).
struct PhoneHandoffView: View {
    @EnvironmentObject private var model: DemoModel
    let reason: String

    var body: some View {
        TheiaScreen(
            title: "Opening phone",
            subtitle: "Simulated handoff",
            tone: .alert,
            cardLabel: "Calling emergency contact",
            headline: "Campus Security (simulated)",
            detail: "No real call is placed. Reason: \(reason). Last known location: \(model.theiaEstimate?.description ?? "unknown").",
            actions: [
                TheiaAction(title: "End call (simulated)") { model.closeEmergency() },
            ],
            audio: .speaking(hint: "Say a button name."),
            onRepeat: { model.say("Campus Security, simulated call.") },
            onEmergency: { model.openEmergencyHelp() }
        )
    }
}
