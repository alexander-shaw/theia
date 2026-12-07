import SwiftUI

/// Home screen (WRS 4.1.1). Voice input arrives in a later checkpoint; emergency help likewise.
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
                TheiaAction(title: "Speak destination") {
                    model.log.record(.user, "Speak destination pressed")
                    model.page = .home
                },
                TheiaAction(title: "Browse rooms") {
                    model.log.record(.user, "Browse rooms pressed")
                    model.page = .destinations
                },
            ],
            audio: .listening(hint: "Say a button name."),
            onRepeat: { model.repeatInstruction() },
            onEmergency: { model.log.record(.user, "Emergency help pressed") }
        )
    }
}
