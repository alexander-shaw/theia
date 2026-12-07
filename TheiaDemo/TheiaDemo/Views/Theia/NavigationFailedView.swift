import SwiftUI

/// Shown when no route can be found (FR-06, NFR-06).
struct NavigationFailedView: View {
    @EnvironmentObject private var model: DemoModel

    private var message: String {
        if case .failed(let text) = model.navState { return text }
        return "No route found"
    }

    var body: some View {
        TheiaScreen(
            title: "Route unavailable",
            subtitle: "Navigation could not start",
            cardLabel: "No route",
            headline: message,
            detail: "Choose another destination.",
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
