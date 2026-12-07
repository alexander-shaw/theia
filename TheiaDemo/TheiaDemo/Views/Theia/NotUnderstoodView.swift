import SwiftUI

/// Recovery screen when the spoken room was not recognized (FR-12).
struct NotUnderstoodView: View {
    @EnvironmentObject private var model: DemoModel
    let heard: String

    var body: some View {
        TheiaScreen(
            title: "Try again",
            subtitle: "Voice input",
            cardLabel: "I didn't catch that",
            headline: "Please say the room name again.",
            detail: heard.isEmpty ? "I heard nothing." : "I heard: \"\(heard)\"",
            actions: [
                TheiaAction(title: "Try again") { model.beginListening() },
                TheiaAction(title: "Browse rooms") {
                    model.log.record(.user, "Browse rooms pressed")
                    model.page = .destinations
                },
            ],
            audio: .speaking(hint: "Say a button name."),
            onRepeat: {
                model.log.record(.user, "Repeat pressed")
                model.say("I didn't catch that. Please try again, or browse the room list.")
            },
            onEmergency: { model.log.record(.user, "Emergency help pressed") }
        )
    }
}
