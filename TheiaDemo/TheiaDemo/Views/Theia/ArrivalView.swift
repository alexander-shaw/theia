import SwiftUI

/// Shown when Theia detects arrival from a beacon (FR-10).
struct ArrivalView: View {
    @EnvironmentObject private var model: DemoModel

    var body: some View {
        TheiaScreen(
            title: "You have arrived",
            subtitle: "Navigation complete",
            cardLabel: "Your destination",
            headline: model.navDestinationName,
            detail: "You have reached your room.",
            actions: [
                TheiaAction(title: "Choose a room") {
                    model.finishNavigation()
                    model.page = .destinations
                },
                TheiaAction(title: "Go home") { model.finishNavigation() },
            ],
            audio: .speaking(hint: "Say a button name."),
            onRepeat: { model.repeatInstruction() },
            onEmergency: { model.log.record(.user, "Emergency help pressed") }
        )
    }
}
