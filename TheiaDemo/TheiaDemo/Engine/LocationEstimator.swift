import Foundation

/// Where Theia believes the person is, taken from the last recognized beacon.
struct LocationEstimate: Equatable {
    let beaconID: String
    let point: GridPoint
    let locationID: String?
    let description: String
}

/// Theia's own idea of where the person is, built only from beacon readings.
/// It never sees the simulator's true position.
final class LocationEstimator {
    enum Status: Equatable {
        case unknown
        case located
        case betweenBeacons
        case unrecognized(String)
        case lost

        var label: String {
            switch self {
            case .unknown: return "unknown"
            case .located: return "located"
            case .betweenBeacons: return "between beacons"
            case .unrecognized(let id): return "unknown beacon \(id) ignored"
            case .lost: return "signal lost"
            }
        }
    }

    enum Update: Equatable {
        case moved(LocationEstimate)
        case unchanged
        case betweenBeacons
        case unrecognized(String)
        case signalLost
        case signalRestored
    }

    let building: Building
    private(set) var estimate: LocationEstimate?
    private(set) var status: Status = .unknown

    init(building: Building) {
        self.building = building
    }

    /// True while Theia has a usable location (FR-07 groundwork).
    var hasValidLocation: Bool {
        status == .located || status == .betweenBeacons
    }

    func process(_ reading: BeaconReading) -> Update {
        switch reading {
        case .unavailable:
            if status == .lost { return .unchanged }
            status = .lost
            return .signalLost
        case .none:
            return processNoBeacon()
        case .beacons(let ids):
            guard let id = ids.first else { return processNoBeacon() }
            return processBeacon(id)
        }
    }

    private func processNoBeacon() -> Update {
        if status == .lost {
            status = .betweenBeacons
            return .signalRestored
        }
        guard estimate != nil, status != .betweenBeacons else { return .unchanged }
        status = .betweenBeacons
        return .betweenBeacons
    }

    private func processBeacon(_ id: String) -> Update {
        guard let beacon = building.beacons.first(where: { $0.id == id }) else {
            status = .unrecognized(id)
            return .unrecognized(id)
        }
        let wasLost = status == .lost
        let same = estimate?.beaconID == id
        if same {
            status = .located
            return wasLost ? .signalRestored : .unchanged
        }
        let newEstimate = makeEstimate(for: beacon)
        estimate = newEstimate
        status = .located
        return .moved(newEstimate)
    }

    private func makeEstimate(for beacon: Beacon) -> LocationEstimate {
        if let locationID = beacon.locationID, let location = building.location(locationID) {
            return LocationEstimate(
                beaconID: beacon.id,
                point: location.point,
                locationID: location.id,
                description: location.name
            )
        }
        return LocationEstimate(
            beaconID: beacon.id,
            point: beacon.point,
            locationID: nil,
            description: "Hallway near beacon \(beacon.id)"
        )
    }
}
