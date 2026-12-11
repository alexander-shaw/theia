import SwiftUI

/// Home screen (WRS 4.1.1).
struct HomeView: View {
    @EnvironmentObject private var model: DemoModel

    var body: some View {
        TheiaScreen(
            title: "THEIA",
            subtitle: "Indoor navigation",
            cardLabel: "Ready to go?",
            headline: "Where do you want to go?",
            detail: "Speak a room name, or browse the room list.",
            actions: [
                TheiaAction(title: "Speak destination") { model.beginListening() },
                TheiaAction(title: "Browse rooms") {
                    model.log.record(.user, "Browse rooms pressed")
                    model.page = .destinations
                },
                TheiaAction(title: "Settings") { model.openSettings() },
                TheiaAction(title: "Privacy and safety") { model.showDisclaimer() },
            ],
            audio: .listening(hint: "Say a button name."),
            onRepeat: { model.repeatInstruction() },
            onEmergency: { model.openEmergencyHelp() }
        )
    }
}
