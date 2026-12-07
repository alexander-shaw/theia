import SwiftUI

/// Asks the person to confirm the room Theia understood (FR-03).
struct ConfirmDestinationView: View {
    @EnvironmentObject private var model: DemoModel
    let destinationID: String

    private var roomName: String {
        model.building.location(destinationID)?.name ?? destinationID
    }

    var body: some View {
        TheiaScreen(
            title: "Confirm room",
            subtitle: "Voice input",
            cardLabel: "You said",
            headline: roomName,
            detail: "Is this the room you want?",
            actions: [
                TheiaAction(title: "Start navigation") { model.confirmDestination(destinationID) },
                TheiaAction(title: "Try again") { model.beginListening() },
            ],
            audio: .speaking(hint: "Say yes or try again."),
            onRepeat: {
                model.log.record(.user, "Repeat pressed")
                model.say("You said \(roomName). Is this the room you want?")
            },
            onEmergency: { model.log.record(.user, "Emergency help pressed") }
        )
    }
}
