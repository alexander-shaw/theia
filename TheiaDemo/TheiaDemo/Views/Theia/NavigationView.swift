import SwiftUI

/// Navigation screen (WRS 4.1.4): the current direction, read aloud.
struct TheiaNavigationView: View {
    @EnvironmentObject private var model: DemoModel

    private var subtitle: String {
        let near = model.theiaEstimate?.description ?? "unknown"
        return "To \(model.navDestinationName) · Near \(near)"
    }

    var body: some View {
        TheiaScreen(
            title: "Navigation",
            subtitle: subtitle,
            cardLabel: "Next direction",
            headline: model.navInstruction ?? "",
            detail: "Directions are read aloud.",
            actions: [
                TheiaAction(title: "Stop navigation") { model.stopNavigation() },
            ],
            audio: .speaking(hint: "Say a button name."),
            onRepeat: { model.repeatInstruction() },
            onEmergency: { model.log.record(.user, "Emergency help pressed") }
        )
    }
}
