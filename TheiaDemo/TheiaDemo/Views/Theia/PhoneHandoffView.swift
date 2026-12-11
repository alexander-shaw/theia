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
            headline: model.settings.contact?.name ?? "No emergency contact set",
            detail: (model.settings.contact.map { "Number: \($0.phone). " } ?? "Set a contact in Settings. ")
                + "Theia has not placed a call. Complete the call in the Phone app. "
                + "Reason: \(reason). Last known location: \(model.theiaEstimate?.description ?? "unknown"). "
                + "(Simulated: the Simulator has no Phone app, and no real call is placed.)",
            actions: [
                TheiaAction(title: "Close Phone (simulated)") { model.closeEmergency() },
            ],
            audio: .speaking(hint: "Complete the call in the Phone app."),
            onRepeat: {
                let who = model.settings.contact.map { " with \($0.name)" } ?? ""
                model.say("The Phone app is open\(who). You complete the call.")
            },
            onEmergency: { model.openEmergencyHelp() }
        )
    }
}
