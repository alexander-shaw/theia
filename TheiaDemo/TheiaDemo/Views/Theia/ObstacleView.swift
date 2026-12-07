import SwiftUI

/// Shown while Theia guides the person around a known obstacle (FR-09).
struct ObstacleView: View {
    @EnvironmentObject private var model: DemoModel

    var body: some View {
        if let obstacle = model.navObstacle {
            TheiaScreen(
                title: "Obstacle ahead",
                subtitle: "To \(model.navDestinationName)",
                tone: .caution,
                cardLabel: "Caution: \(obstacle.name)",
                headline: model.navInstruction ?? obstacle.guidance,
                detail: "Known obstacle from the building map (simulated).",
                actions: [
                    TheiaAction(title: "Stop navigation") { model.stopNavigation() },
                ],
                audio: .speaking(hint: "Say a button name."),
                onRepeat: { model.repeatInstruction() },
                onEmergency: { model.openEmergencyHelp() }
            )
        }
    }
}
