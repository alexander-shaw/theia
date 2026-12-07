import Foundation

/// Shared state for the whole demo: the building data, the presenter event log and the walking simulator.
@MainActor
final class DemoModel: ObservableObject {
    let building: Building
    let log: EventLog
    let simulator: WalkSimulator

    init(building: Building, log: EventLog = EventLog()) {
        self.building = building
        self.log = log
        self.simulator = WalkSimulator(building: building, log: log)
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
}
