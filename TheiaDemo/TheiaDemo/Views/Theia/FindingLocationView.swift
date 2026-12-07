import SwiftUI

/// Shown while Theia has no valid location yet (FR-07).
struct FindingLocationView: View {
    @EnvironmentObject private var model: DemoModel

    var body: some View {
        TheiaScreen(
            title: "Finding location",
            subtitle: "Destination: \(model.navDestinationName)",
            cardLabel: "Before you start",
            headline: "Please wait.",
            detail: "Finding your current location. Stay where you are.",
            actions: [
                TheiaAction(title: "Cancel navigation") { model.stopNavigation() },
            ],
            audio: .speaking(hint: "Say a button name."),
            onRepeat: { model.repeatInstruction() },
            onEmergency: { model.log.record(.user, "Emergency help pressed") }
        )
    }
}
