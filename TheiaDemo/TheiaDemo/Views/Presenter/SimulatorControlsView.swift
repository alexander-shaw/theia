import SwiftUI

/// Presenter controls for the simulated person: start position, auto-walk, and a D-pad.
/// Observes the simulator directly because nested ObservableObjects do not propagate changes.
struct SimulatorControlsView: View {
    let building: Building
    @ObservedObject var simulator: WalkSimulator

    @State private var startID = "entrance"
    @State private var walkToID = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Start at")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 90, alignment: .leading)
                Picker("Start at", selection: $startID) {
                    ForEach(building.destinations) { location in
                        Text(location.name).tag(location.id)
                    }
                }
                .accessibilityLabel("Start at")
                Button("Reset") { simulator.reset(to: startID) }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Reset person to start location")
            }

            HStack {
                Text("Auto-walk to")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 90, alignment: .leading)
                Picker("Walk to", selection: $walkToID) {
                    Text("Choose a destination").tag("")
                    ForEach(building.destinations) { location in
                        Text(location.name).tag(location.id)
                    }
                }
                .accessibilityLabel("Walk to")
                .onChange(of: walkToID) { _, newValue in
                    guard !newValue.isEmpty else { return }
                    planRoute(to: newValue)
                }
            }

            HStack(spacing: 8) {
                Button("Start") { simulator.start() }
                    .buttonStyle(.borderedProminent)
                    .accessibilityLabel("Start auto-walk")
                Button("Pause") { simulator.pause() }
                    .accessibilityLabel("Pause auto-walk")
                Button("Next Step") { simulator.stepAlongPath() }
                    .accessibilityLabel("Take next step along the route")
                Button("Enable keyboard") {
                    NotificationCenter.default.post(name: .theiaRefocusKeyboard, object: nil)
                }
                .accessibilityLabel("Enable keyboard arrow keys")
            }
            .buttonStyle(.bordered)
            .font(.callout)

            HStack(alignment: .center, spacing: 16) {
                dpad
                VStack(alignment: .leading, spacing: 4) {
                    Text("Steps: \(simulator.stepCount)  Position: (\(simulator.position.x), \(simulator.position.y))  Facing: \(simulator.heading.rawValue)")
                        .font(.callout.monospacedDigit())
                    if let floor = building.floor(at: simulator.position) {
                        Text("On \(floor.name)").font(.callout.weight(.semibold))
                    }
                    if let ride = building.transitionTarget(from: simulator.position) {
                        Button {
                            simulator.ride()
                        } label: {
                            let floor = building.floor(at: ride.to)?.name ?? "other floor"
                            Label(
                                ride.kind == .elevator ? "Ride elevator to \(floor) (E)" : "Take stairs to \(floor) (E)",
                                systemImage: ride.kind == .elevator ? "arrow.up.arrow.down.square.fill" : "figure.stairs"
                            )
                        }
                        .buttonStyle(.borderedProminent)
                        .font(.callout.weight(.semibold))
                    }
                    Text("Keys: arrows or W A S D walk, E elevator or stairs, F fall, L beacon signal, R repeat")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func planRoute(to destinationID: String) {
        let planner = RoutePlanner(building: building)
        let name = building.location(destinationID)?.name ?? destinationID
        switch planner.plan(from: simulator.position, to: destinationID) {
        case .route(let route):
            simulator.setAutoPath(route.cells)
            let text = InstructionGenerator(building: building)
                .instructions(for: route)
                .map(\.text)
                .joined(separator: " | ")
            simulator.log.record(.navigation, "Route to \(name): \(text)")
        case .alreadyThere:
            simulator.setAutoPath([])
            simulator.log.record(.navigation, "Already at \(name)")
        case .noRoute(let message):
            simulator.setAutoPath([])
            simulator.log.record(.navigation, message)
        case .unknownDestination(let id):
            simulator.setAutoPath([])
            simulator.log.record(.navigation, "Unknown destination \(id)")
        }
    }

    private var dpad: some View {
        VStack(spacing: 2) {
            arrowButton(.north, symbol: "arrow.up")
            HStack(spacing: 2) {
                arrowButton(.west, symbol: "arrow.left")
                arrowButton(.south, symbol: "arrow.down")
                arrowButton(.east, symbol: "arrow.right")
            }
        }
    }

    private func arrowButton(_ direction: WalkSimulator.Direction, symbol: String) -> some View {
        Button {
            simulator.move(direction)
        } label: {
            Image(systemName: symbol)
                .frame(width: 32, height: 28)
        }
        .buttonStyle(.bordered)
        .accessibilityLabel("Walk \(direction.rawValue)")
    }
}
