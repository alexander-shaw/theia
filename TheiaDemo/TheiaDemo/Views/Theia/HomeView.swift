import SwiftUI

/// Home screen (WRS 4.1.1). Actions are wired to the event log for now;
/// destination selection, voice input and emergency help arrive in later checkpoints.
struct HomeView: View {
    @EnvironmentObject private var log: EventLog

    var body: some View {
        TheiaScreen(
            title: "THEIA",
            subtitle: "Indoor navigation",
            cardLabel: "Ready to go?",
            headline: "Where do you want to go?",
            detail: "Speak a room name, or browse the room list.",
            actions: [
                TheiaAction(title: "Speak destination") { log.record(.user, "Speak destination pressed") },
                TheiaAction(title: "Browse rooms") { log.record(.user, "Browse rooms pressed") },
            ],
            audio: .listening(hint: "Say a button name."),
            onRepeat: { log.record(.user, "Repeat pressed") },
            onEmergency: { log.record(.user, "Emergency help pressed") }
        )
    }
}
