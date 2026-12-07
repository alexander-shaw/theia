import SwiftUI

/// Shown when the beacon signal is lost during navigation (FR-05, FR-15).
struct LocationLostView: View {
    @EnvironmentObject private var model: DemoModel

    var body: some View {
        TheiaScreen(
            title: "Location lost",
            subtitle: "To \(model.navDestinationName)",
            tone: .caution,
            cardLabel: "Please stop walking",
            headline: "Theia cannot find your location.",
            detail: "Stay where you are. Navigation resumes when the beacon signal returns.",
            actions: [
                TheiaAction(title: "Find location") { model.findLocation() },
                TheiaAction(title: "Stop navigation") { model.stopNavigation() },
            ],
            audio: .speaking(hint: "Say a button name."),
            onRepeat: { model.repeatInstruction() },
            onEmergency: { model.openEmergencyHelp() }
        )
    }
}
