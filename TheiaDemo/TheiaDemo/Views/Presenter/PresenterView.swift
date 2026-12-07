import SwiftUI

/// Presenter simulation pane: floor plan, simulation controls and the event log.
/// The pane itself observes nothing; each part observes only what it shows, so one log line
/// does not redraw the floor plan and one step does not rebuild the controls.
struct PresenterView: View {
    let model: DemoModel

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width >= 700
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Presenter simulation")
                            .font(.title2.weight(.bold))
                            .accessibilityAddTraits(.isHeader)
                        Spacer()
                        SimulatedBadge()
                    }
                    if wide {
                        HStack(alignment: .top, spacing: 16) {
                            mapColumn
                                .frame(width: geo.size.width * 0.42)
                            controlColumn
                        }
                    } else {
                        mapColumn
                        controlColumn
                    }
                }
                .padding(16)
            }
        }
        .background(Color(white: 0.96))
    }

    private var mapColumn: some View {
        VStack(alignment: .leading, spacing: 8) {
            PresenterFloorPlan(model: model, simulator: model.simulator)
                .frame(maxWidth: .infinity)
                .frame(height: 360)
            FloorPlanLegend()
            if model.usesRadio {
                Text("Orange cross: Theia's computed fix with its uncertainty. Dashed circles: estimated range to the strongest beacons. Red dashes: error to the true position.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            TheiaThinksLine(model: model)
        }
    }

    private var controlColumn: some View {
        VStack(alignment: .leading, spacing: 12) {
            if model.usesRadio {
                SignalDashboardView(monitor: model.monitor)
            }
            SignalControlsView(model: model)
            SimulatorControlsView(building: model.building, simulator: model.simulator)
            EventLogPanel(log: model.log)
                .frame(height: 260)
        }
    }
}

/// "Theia thinks" status line, observing only the model.
struct TheiaThinksLine: View {
    @ObservedObject var model: DemoModel

    var body: some View {
        let place = model.theiaEstimate?.description ?? "Unknown"
        let text = "Theia thinks: \(place) — \(model.theiaStatus.label)"
        Text(text)
            .font(.callout.weight(.semibold))
            .accessibilityLabel(text)
    }
}

/// Event log wrapper that observes only the log.
struct EventLogPanel: View {
    @ObservedObject var log: EventLog

    var body: some View {
        EventLogView(entries: log.entries)
    }
}

/// Floor plan wired to the simulator and the model. A separate view so it observes both directly.
struct PresenterFloorPlan: View {
    @ObservedObject var model: DemoModel
    @ObservedObject var simulator: WalkSimulator

    var body: some View {
        ZStack {
            FloorPlanView(
                building: model.building,
                person: simulator.position,
                estimated: model.theiaEstimate?.point,
                route: model.navState.isNavigating ? model.navRouteCells : simulator.autoPath,
                activeBeaconIDs: model.activeBeaconIDs
            )
            if model.usesRadio {
                SignalOverlayView(monitor: model.monitor, building: model.building)
            }
        }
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
            if model.usesRadio {
                Picker("Radio noise", selection: Binding(
                    get: { model.radioNoise },
                    set: { model.setRadioNoise($0) }
                )) {
                    Text("Low noise").tag(1.0)
                    Text("Normal").tag(2.0)
                    Text("High noise").tag(4.0)
                }
                .pickerStyle(.segmented)
                .accessibilityLabel("Radio noise")
            }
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

    /// Only the newest lines are drawn; the full history stays in the log.
    static let visibleCount = 80

    private static let timeFormat: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    private var visible: ArraySlice<EventLog.Entry> {
        entries.suffix(Self.visibleCount)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Event log").font(.headline)
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(visible) { entry in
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
                    }
                    .padding(.horizontal, 6)
                }
                .background(Color.white)
                .onChange(of: entries.last?.id) { _, last in
                    if let last { proxy.scrollTo(last, anchor: .bottom) }
                }
            }
        }
    }
}
