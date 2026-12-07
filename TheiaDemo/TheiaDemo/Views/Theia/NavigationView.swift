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
            cardContent: model.navProgress.map { AnyView(TurnProgressView(progress: $0)) },
            actions: [
                TheiaAction(title: "Stop navigation") { model.stopNavigation() },
            ],
            audio: .speaking(hint: "Say a button name."),
            onRepeat: { model.repeatInstruction() },
            onEmergency: { model.openEmergencyHelp() }
        )
    }
}

/// Live turn-by-turn panel: a large arrow, the steps left to the turn, and progress along the route.
/// Shape and text carry the meaning, not color (NFR-02).
struct TurnProgressView: View {
    let progress: NavigationSession.Progress

    private var symbol: String {
        if progress.offRouteSteps >= NavigationSession.offRouteSteps { return "arrow.triangle.2.circlepath" }
        switch progress.turn {
        case .left: return "arrow.turn.up.left"
        case .right: return "arrow.turn.up.right"
        case .straight: return "arrow.up"
        case .arrive: return "mappin.and.ellipse"
        }
    }

    private var countdown: String {
        if progress.offRouteSteps >= NavigationSession.offRouteSteps { return "Off route. Checking your position." }
        let steps = progress.stepsToTurn == 1 ? "1 step" : "\(progress.stepsToTurn) steps"
        switch progress.turn {
        case .left, .right:
            return progress.stepsToTurn == 0 ? "Turn \(progress.turn.rawValue) now" : "Turn \(progress.turn.rawValue) in \(steps)"
        case .straight:
            return "Straight for \(steps)"
        case .arrive:
            return progress.stepsToTurn == 0 ? "Arriving" : "Arrive in \(steps)"
        }
    }

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 54, weight: .bold))
                .frame(width: 72, height: 72)
                .overlay(RoundedRectangle(cornerRadius: TheiaTheme.corner).stroke(TheiaTheme.border, lineWidth: 2))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) {
                Text(countdown)
                    .font(.title2.weight(.bold))
                ProgressView(value: progress.fraction)
                    .tint(TheiaTheme.ink)
                Text("\(progress.walked) of \(progress.total) steps")
                    .font(.subheadline)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(countdown). \(progress.walked) of \(progress.total) steps walked.")
    }
}
