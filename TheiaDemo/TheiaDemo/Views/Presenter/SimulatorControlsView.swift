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
                Picker("Walk to", selection: $walkToID) {
                    Text("Choose").tag("")
                    ForEach(building.destinations) { location in
                        Text(location.name).tag(location.id)
                    }
                }
                .accessibilityLabel("Walk to")
                .onChange(of: walkToID) { _, newValue in
                    guard !newValue.isEmpty else { return }
                    simulator.setAutoPath(simulator.demoPath(to: newValue))
                }
            }

            HStack(spacing: 8) {
                Button("Start") { simulator.start() }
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
                    Text("Arrow keys walk the person (Simulator: I/O > Keyboard > Connect Hardware Keyboard)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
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
