import Foundation

/// Which Theia screen is shown while no navigation is active.
enum TheiaPage: Equatable {
    case home
    case destinations
    case confirm(String)
    case listening
    case notUnderstood(String)
}

/// Shared state for the whole demo: the building data, the presenter event log, the walking simulator,
/// the simulated beacons and Theia's location estimate.
///
/// This class is the simulation glue: it may read the simulator's true position to produce beacon readings.
/// The estimator only ever receives those readings.
@MainActor
final class DemoModel: ObservableObject {
    let building: Building
    let log: EventLog
    let simulator: WalkSimulator
    let emitter: BeaconEmitter
    let estimator: LocationEstimator
    let speaker: Speaker
    let navigation: NavigationSession
    let matcher: DestinationMatcher

    @Published private(set) var theiaEstimate: LocationEstimate?
    @Published private(set) var theiaStatus: LocationEstimator.Status = .unknown
    @Published private(set) var activeBeaconIDs: Set<String> = []
    @Published var page: TheiaPage = .home
    @Published private(set) var navState: NavigationSession.State = .idle
    @Published private(set) var lastSpoken: String = ""
    @Published private(set) var navInstruction: String?
    @Published private(set) var navRouteCells: [GridPoint] = []
    @Published private(set) var navObstacle: Obstacle?

    init(building: Building, log: EventLog = EventLog(), speaker: Speaker = RecordingSpeaker()) {
        self.building = building
        self.log = log
        self.speaker = speaker
        self.navigation = NavigationSession(building: building)
        self.matcher = DestinationMatcher(building: building)
        self.simulator = WalkSimulator(building: building, log: log)
        self.emitter = BeaconEmitter(building: building)
        self.estimator = LocationEstimator(building: building)
        // The closure is created in this main-actor initializer, so it runs on the main actor.
        simulator.onStep = { [weak self] point in
            self?.handleStep(point)
        }
        // Theia learns its starting location from the first reading.
        handleStep(simulator.position)
    }

    static func live() -> DemoModel {
        do {
            let building = try BuildingLoader.load()
            let model = DemoModel(building: building, speaker: SystemSpeaker())
            model.log.record(
                .system,
                "Loaded \(building.name): \(building.destinations.count) destinations, \(building.beacons.count) beacons"
            )
            return model
        } catch {
            fatalError("building.json missing or invalid: \(error)")
        }
    }

    // MARK: Simulation controls

    func handleStep(_ point: GridPoint) {
        deliver(emitter.read(at: point))
    }

    func injectUnknownBeacon() {
        deliver(emitter.unknownBeaconReading())
    }

    func setSignal(available: Bool) {
        emitter.signalAvailable = available
        log.record(.system, available ? "Signal restored" : "Signal loss simulated")
        handleStep(simulator.position)
    }

    // MARK: Navigation and speech

    func startNavigation(to destinationID: String) {
        let name = building.location(destinationID)?.name ?? destinationID
        log.record(.user, "Start navigation to \(name)")
        perform(navigation.start(
            destinationID: destinationID,
            estimate: estimator.estimate,
            hasValidLocation: estimator.hasValidLocation
        ))
    }

    // MARK: Voice destination

    func beginListening() {
        log.record(.user, "Speak destination pressed")
        speaker.stopSpeaking()
        page = .listening
    }

    /// Handles what the person said (or typed as simulated voice) on the listening screen.
    func handleSpokenText(_ text: String) {
        let heard = text.trimmingCharacters(in: .whitespacesAndNewlines)
        log.record(.user, heard.isEmpty ? "Heard nothing" : "Heard: \"\(heard)\"")
        switch matcher.match(heard) {
        case .destination(let id):
            let name = building.location(id)?.name ?? id
            page = .confirm(id)
            say("You said \(name). Is this the room you want?")
        case .command(.repeatLast):
            say(NavigationSession.idleText)
        case .command(.stop):
            page = .home
            say("Cancelled.")
        case .command(.emergency):
            log.record(.user, "Emergency requested by voice")
            page = .home
        case .ambiguous(let ids):
            let names = ids.map { building.location($0)?.name ?? $0 }
            page = .notUnderstood(heard)
            say("I heard more than one room: \(names.joined(separator: " or ")). Please try again.")
        case .noMatch:
            page = .notUnderstood(heard)
            say("I didn't catch that. Please try again, or browse the room list.")
        }
    }

    func confirmDestination(_ id: String) {
        let name = building.location(id)?.name ?? id
        log.record(.user, "Confirmed \(name)")
        page = .home
        startNavigation(to: id)
    }

    func stopNavigation() {
        log.record(.user, "Stop navigation pressed")
        perform(navigation.stop())
    }

    /// Returns to the idle state silently (after arrival or a failed route).
    func finishNavigation() {
        navigation.reset()
        page = .home
        refreshNavigation()
    }

    func repeatInstruction() {
        log.record(.user, "Repeat pressed")
        perform(navigation.repeatInstruction())
    }

    /// Asks Theia to look for a location again after signal loss. Re-reads the beacons (simulation glue).
    func findLocation() {
        log.record(.user, "Find location pressed")
        say(NavigationSession.searchingText)
        handleStep(simulator.position)
    }

    /// Speaks a line for screens that only announce something.
    func say(_ text: String) {
        perform([.speak(text)])
    }

    func perform(_ outputs: [NavigationSession.Output]) {
        for output in outputs {
            switch output {
            case .speak(let text):
                speaker.speak(text)
                lastSpoken = text
                log.record(.speech, "Theia says: \(text)")
            case .log(let text):
                log.record(.navigation, text)
            }
        }
        refreshNavigation()
    }

    private func refreshNavigation() {
        navState = navigation.state
        navInstruction = navigation.currentInstruction?.text
        navRouteCells = navigation.remainingCells
        navObstacle = navigation.activeObstacle
    }

    /// The destination of the current navigation, if there is one.
    var navDestinationID: String? {
        switch navState {
        case .findingLocation(let id), .navigating(let id), .arrived(let id), .locationLost(let id):
            return id
        case .idle, .failed:
            return nil
        }
    }

    var navDestinationName: String {
        guard let id = navDestinationID else { return "" }
        return building.location(id)?.name ?? id
    }

    // MARK: Delivering readings to Theia

    private func deliver(_ reading: BeaconReading) {
        switch reading {
        case .beacons(let ids):
            log.record(.beacon, "Beacons in range: \(ids.joined(separator: ", "))")
            activeBeaconIDs = Set(ids)
        case .none:
            log.record(.beacon, "No beacon in range")
            activeBeaconIDs = []
        case .unavailable:
            log.record(.beacon, "Beacon signal unavailable")
            activeBeaconIDs = []
        }

        let update = estimator.process(reading)
        switch update {
        case .moved(let estimate):
            log.record(.location, "Theia location: \(estimate.description) (\(estimate.beaconID))")
            perform(navigation.locationChanged(estimate))
        case .unrecognized(let id):
            log.record(.location, "Unknown beacon \(id) ignored. Location unchanged.")
        case .signalLost:
            log.record(.location, "Location unavailable")
            perform(navigation.signalLost())
            if simulator.isAutoWalking {
                simulator.pause()
                log.record(.system, "Simulated person stops walking")
            }
        case .signalRestored:
            log.record(.location, "Location signal restored")
            perform(navigation.signalRestored(
                estimate: estimator.estimate,
                hasValidLocation: estimator.hasValidLocation
            ))
        case .betweenBeacons:
            log.record(.location, "Between beacons; keeping last location")
        case .unchanged:
            break
        }

        theiaEstimate = estimator.estimate
        theiaStatus = estimator.status
    }
}
