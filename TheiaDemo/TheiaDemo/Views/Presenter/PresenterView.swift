import SwiftUI

/// Presenter simulation pane: floor plan, simulation controls and the event log.
/// The pane itself observes nothing; each part observes only what it shows, so one log line
/// does not redraw the floor plan and one step does not rebuild the controls.
struct PresenterView: View {
    let model: DemoModel

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width >= 1000
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    header
                    if wide {
                        HStack(alignment: .top, spacing: 14) {
                            mapColumn
                                .frame(width: geo.size.width * 0.5)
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
        .background(PresenterStyle.page)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Presenter simulation")
                        .font(.title2.weight(.heavy))
                        .accessibilityAddTraits(.isHeader)
                    Text("Where the person really is, and what Theia works out from beacon signals.")
                        .font(.subheadline)
                        .opacity(0.85)
                }
                Spacer()
                SimulatedBadge()
            }
            TheiaThinksLine(model: model)
        }
        .foregroundStyle(.white)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(LinearGradient(
                    colors: [TheiaTheme.inkDeep, TheiaTheme.ink],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
        )
    }

    private var mapColumn: some View {
        PresenterCard(title: "Floor plan", symbol: "map.fill") {
            VStack(alignment: .leading, spacing: 10) {
                PresenterFloorPlan(model: model, simulator: model.simulator)
                    .frame(maxWidth: .infinity, maxHeight: 640)
                FloorPlanLegend()
                if model.usesRadio {
                    Text("Orange cross: Theia's computed fix with its uncertainty. Dashed circles: estimated range to the strongest beacons. Red dashes: error to the true position.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var controlColumn: some View {
        VStack(alignment: .leading, spacing: 14) {
            PresenterCard(title: "Walk the person", symbol: "figure.walk") {
                SimulatorControlsView(building: model.building, simulator: model.simulator)
            }
            PresenterCard(title: "Scenario controls", symbol: "slider.horizontal.3") {
                SignalControlsView(model: model)
            }
            if model.usesRadio {
                SignalDashboardView(monitor: model.monitor)
            }
            PresenterCard(title: "Event log", symbol: "list.bullet.rectangle") {
                EventLogPanel(log: model.log)
                    .frame(height: 260)
            }
        }
        .tint(TheiaTheme.ink)
    }
}

/// Shared presenter colors.
enum PresenterStyle {
    static let page = Color(red: 0.93, green: 0.95, blue: 0.96)
}

/// White section card with an icon title, used for every presenter section.
struct PresenterCard<Content: View>: View {
    let title: String
    let symbol: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: symbol)
                .font(.headline)
                .foregroundStyle(TheiaTheme.ink)
                .accessibilityAddTraits(.isHeader)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.06), radius: 8, y: 3)
        )
    }
}

/// "Theia thinks" status chip, observing only the model.
struct TheiaThinksLine: View {
    @ObservedObject var model: DemoModel

    var body: some View {
        let place = model.theiaEstimate?.description ?? "Unknown"
        let text = "Theia thinks: \(place) — \(model.theiaStatus.label)"
        Label(text, systemImage: "location.fill.viewfinder")
            .font(.callout.weight(.semibold))
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Capsule().fill(Color.white.opacity(0.16)))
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
        // Shows the floor the person is on; it switches by itself after an elevator or stairs ride.
        let viewport = model.building.viewport(for: simulator.position)
        let floor = model.building.floor(at: simulator.position)
        ZStack(alignment: .topLeading) {
            FloorPlanView(
                building: model.building,
                person: simulator.position,
                estimated: model.theiaEstimate?.point,
                route: model.navState.isNavigating ? model.navRouteCells : simulator.autoPath,
                activeBeaconIDs: model.activeBeaconIDs,
                viewport: viewport
            )
            if model.usesRadio {
                SignalOverlayView(monitor: model.monitor, building: model.building, viewport: viewport)
            }
            if let floor {
                Label(floor.name, systemImage: "building.2")
                    .font(.callout.weight(.heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(TheiaTheme.ink))
                    .padding(8)
                    .accessibilityLabel("Showing \(floor.name)")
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
            Button {
                model.resetDisclaimer()
            } label: {
                Label("Show first-launch disclaimer", systemImage: "lock.shield")
            }
            .accessibilityLabel("Show first-launch disclaimer")
            .buttonStyle(.bordered)
            .font(.callout)
            Button {
                model.simulateFall()
            } label: {
                Label("Simulate fall (F)", systemImage: "figure.fall")
            }
            .accessibilityLabel("Simulate fall")
            .buttonStyle(.borderedProminent)
            .tint(TheiaTheme.danger)
            .font(.callout.weight(.semibold))
        }
    }
}

/// Marks content that is simulated rather than verified real-world behaviour (NFR-08).
struct SimulatedBadge: View {
    var body: some View {
        Label("SIMULATED", systemImage: "testtube.2")
            .font(.caption.weight(.heavy))
            .foregroundStyle(Color(red: 0.35, green: 0.2, blue: 0.0))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Capsule().fill(Color(red: 1.0, green: 0.8, blue: 0.4)))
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

    /// Dark chip colors, each with white text above 4.5:1 contrast. The kind is also written out.
    static func color(_ kind: EventLog.Kind) -> Color {
        switch kind {
        case .system: return Color(white: 0.35)
        case .user: return Color(red: 0.1, green: 0.35, blue: 0.75)
        case .beacon: return Color(red: 0.45, green: 0.2, blue: 0.65)
        case .location: return Color(red: 0.0, green: 0.42, blue: 0.42)
        case .navigation: return Color(red: 0.05, green: 0.45, blue: 0.2)
        case .speech: return Color(red: 0.55, green: 0.33, blue: 0.0)
        case .emergency: return Color(red: 0.7, green: 0.07, blue: 0.11)
        }
    }

    private var visible: ArraySlice<EventLog.Entry> {
        entries.suffix(Self.visibleCount)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(visible) { entry in
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(Self.timeFormat.string(from: entry.time))
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                                Text(entry.kind.rawValue)
                                    .font(.caption2.weight(.heavy).monospaced())
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(Self.color(entry.kind)))
                                    .frame(width: 88, alignment: .leading)
                                Text(entry.message).font(.callout)
                            }
                            .padding(.vertical, 1)
                            .id(entry.id)
                        }
                    }
                    .padding(.horizontal, 6)
                }
                .background(PresenterStyle.page.opacity(0.5))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .onChange(of: entries.last?.id) { _, last in
                    if let last { proxy.scrollTo(last, anchor: .bottom) }
                }
            }
        }
    }
}
