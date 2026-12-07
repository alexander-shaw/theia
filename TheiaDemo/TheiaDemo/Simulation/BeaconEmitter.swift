import Foundation

/// Simulated beacons: turns the true position into the identifiers a phone would hear.
/// Lives on the simulation side, so it may look at positions; Theia only sees its readings.
@MainActor
final class BeaconEmitter: ObservableObject {
    let building: Building

    @Published var signalAvailable = true
    @Published private(set) var lastReading: BeaconReading = .none

    init(building: Building) {
        self.building = building
    }

    @discardableResult
    func read(at position: GridPoint) -> BeaconReading {
        let reading: BeaconReading
        if !signalAvailable {
            reading = .unavailable
        } else {
            let ids = building.beacons(inRangeOf: position).map(\.id)
            reading = ids.isEmpty ? .none : .beacons(ids)
        }
        lastReading = reading
        return reading
    }

    /// A reading with an identifier the building does not know, for the presenter's "Inject unknown beacon" control.
    func unknownBeaconReading() -> BeaconReading {
        let reading = BeaconReading.beacons(["B99"])
        lastReading = reading
        return reading
    }
}
