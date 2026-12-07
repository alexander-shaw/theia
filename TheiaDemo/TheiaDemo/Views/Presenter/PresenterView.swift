import SwiftUI

/// Presenter simulation pane: floor plan, simulation controls and the event log.
struct PresenterView: View {
    @EnvironmentObject private var log: EventLog
    @EnvironmentObject private var model: DemoModel

    private var theiaThinks: String {
        let place = model.theiaEstimate?.description ?? "Unknown"
        return "Theia thinks: \(place) — \(model.theiaStatus.label)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Presenter simulation")
                    .font(.title2.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                SimulatedBadge()
            }

            PresenterFloorPlan(model: model, simulator: model.simulator)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            FloorPlanLegend()

            Text(theiaThinks)
                .font(.callout.weight(.semibold))
                .accessibilityLabel(theiaThinks)

            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    SignalControlsView(model: model)
                    SimulatorControlsView(building: model.building, simulator: model.simulator)
                }
            }
            .frame(maxHeight: 230)

            EventLogView(entries: log.entries)
                .frame(height: 140)
        }
        .padding(16)
        .background(Color(white: 0.96))
    }
}

/// Floor plan wired to the simulator and the model. A separate view so it observes both directly.
struct PresenterFloorPlan: View {
    @ObservedObject var model: DemoModel
    @ObservedObject var simulator: WalkSimulator

    var body: some View {
        FloorPlanView(
            building: model.building,
            person: simulator.position,
            estimated: model.theiaEstimate?.point,
            route: model.navState.isNavigating ? model.navRouteCells : simulator.autoPath,
            activeBeaconIDs: model.activeBeaconIDs
        )
    }
}

/// Presenter controls for the simulated beacon signal.
struct SignalControlsView: View {
    @ObservedObject var model: DemoModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Beacon signal", isOn: Binding(
                get: { model.emitter.signalAvailable },
                set: { model.setSignal(available: $0) }
            ))
            .accessibilityLabel("Beacon signal")
            HStack {
                Button("Follow Theia's route") {
                    model.simulator.setAutoPath(model.navRouteCells)
                    model.simulator.start()
                }
                .accessibilityLabel("Follow Theia's route")
                Button("Inject unknown beacon") { model.injectUnknownBeacon() }
                    .accessibilityLabel("Inject unknown beacon")
            }
            .buttonStyle(.bordered)
            .font(.callout)
            Button("Simulate fall (F)") { model.simulateFall() }
                .accessibilityLabel("Simulate fall")
                .buttonStyle(.bordered)
                .font(.callout)
        }
    }
}

/// Marks content that is simulated rather than verified real-world behaviour (NFR-08).
struct SimulatedBadge: View {
    var body: some View {
        Text("SIMULATED")
            .font(.caption.weight(.heavy))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.orange.opacity(0.2))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.orange, lineWidth: 1.5))
            .accessibilityLabel("Simulated capability")
    }
}

struct EventLogView: View {
    let entries: [EventLog.Entry]

    private static let timeFormat: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Event log").font(.headline)
            ScrollViewReader { proxy in
                List(entries) { entry in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(Self.timeFormat.string(from: entry.time))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                        Text(entry.kind.rawValue)
                            .font(.caption.weight(.bold).monospaced())
                            .frame(width: 84, alignment: .leading)
                        Text(entry.message).font(.callout)
                    }
                    .id(entry.id)
                }
                .listStyle(.plain)
                .onChange(of: entries.last?.id) { _, last in
                    if let last { proxy.scrollTo(last, anchor: .bottom) }
                }
            }
        }
    }
}
