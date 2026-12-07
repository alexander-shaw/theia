import Foundation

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

    @Published private(set) var theiaEstimate: LocationEstimate?
    @Published private(set) var theiaStatus: LocationEstimator.Status = .unknown
    @Published private(set) var activeBeaconIDs: Set<String> = []

    init(building: Building, log: EventLog = EventLog()) {
        self.building = building
        self.log = log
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
            let model = DemoModel(building: building)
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
        case .unrecognized(let id):
            log.record(.location, "Unknown beacon \(id) ignored. Location unchanged.")
        case .signalLost:
            log.record(.location, "Location unavailable")
        case .signalRestored:
            log.record(.location, "Location signal restored")
        case .betweenBeacons:
            log.record(.location, "Between beacons; keeping last location")
        case .unchanged:
            break
        }

        theiaEstimate = estimator.estimate
        theiaStatus = estimator.status
    }
}
