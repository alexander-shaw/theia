import SwiftUI

/// Mock of the handoff to the Phone app. Theia only opens Phone; the user completes the call, and
/// Theia never claims that a call was placed or connected (WRS 2.2.8, NFR-05).
struct PhoneHandoffView: View {
    @EnvironmentObject private var model: DemoModel
    let reason: String

    var body: some View {
        TheiaScreen(
            title: "Opening Phone",
            subtitle: "Simulated handoff",
            tone: .alert,
            cardLabel: "Opening Phone: you complete the call",
            headline: "Your emergency contact",
            detail: "Theia has not placed a call. Complete the call in the Phone app. "
                + "Reason: \(reason). Last known location: \(model.theiaEstimate?.description ?? "unknown"). "
                + "(Simulated: the Simulator has no Phone app, and no real call is placed.)",
            actions: [
                TheiaAction(title: "Close Phone (simulated)") { model.closeEmergency() },
            ],
            audio: .speaking(hint: "Complete the call in the Phone app."),
            onRepeat: { model.say("The Phone app is open. You complete the call.") },
            onEmergency: { model.openEmergencyHelp() }
        )
    }
}
