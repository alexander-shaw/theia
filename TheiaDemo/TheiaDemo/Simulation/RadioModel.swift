import Foundation

/// Simulated radio environment. Lives on the simulation side, so it may use the true position.
/// Theia only ever sees the `BeaconScan` it produces.
struct RadioModel {
    /// Extra loss, in dB, when the beacon is on another floor.
    static let floorLoss = 40.0

    let building: Building
    var profile: RadioProfile

    init(building: Building, profile: RadioProfile = .standard) {
        self.building = building
        self.profile = profile
    }

    /// Non-walkable cells crossed by the straight line between two cell centers, endpoints excluded.
    func wallCells(from a: GridPoint, to b: GridPoint) -> Int {
        let ax = Double(a.x)
        let ay = Double(a.y)
        let dx = Double(b.x) - ax
        let dy = Double(b.y) - ay
        let length = (dx * dx + dy * dy).squareRoot()
        let steps = max(1, Int((length / 0.25).rounded(.up)))
        var seen: Set<GridPoint> = []
        for i in 0...steps {
            let t = Double(i) / Double(steps)
            let cell = GridPoint(x: Int((ax + t * dx).rounded()), y: Int((ay + t * dy).rounded()))
            if cell == a || cell == b { continue }
            if !building.isWalkable(cell) { seen.insert(cell) }
        }
        return seen.count
    }

    /// Noise-free signal strength of a beacon at a cell.
    func expectedRSSI(of beacon: Beacon, at p: GridPoint) -> Double {
        let dx = Double(beacon.point.x - p.x)
        let dy = Double(beacon.point.y - p.y)
        let meters = (dx * dx + dy * dy).squareRoot() * profile.metersPerCell
        let walls = Double(wallCells(from: beacon.point, to: p))
        let loss = min(profile.maxWallLoss, profile.wallLossPerCell * walls)
        // A concrete floor between beacon and phone blocks most of the signal.
        let floorLoss = building.floor(at: beacon.point) != building.floor(at: p) ? Self.floorLoss : 0
        return profile.rssi(atMeters: meters) - loss - floorLoss
    }

    /// A scan at a cell with Gaussian noise drawn from `rng`. Strongest first, ties by id.
    func scan<G: RandomNumberGenerator>(at p: GridPoint, using rng: inout G) -> BeaconScan {
        var samples: [BeaconSample] = []
        for beacon in building.beacons {
            var value = expectedRSSI(of: beacon, at: p)
            if profile.noiseSigma != 0 {
                value += profile.noiseSigma * rng.nextGaussian()
            }
            if value >= profile.sensitivity {
                samples.append(BeaconSample(beaconID: beacon.id, rssi: value))
            }
        }
        return BeaconScan(samples: BeaconScan.sorted(samples))
    }

    /// A noise-free scan.
    func scan(at p: GridPoint) -> BeaconScan {
        var samples: [BeaconSample] = []
        for beacon in building.beacons {
            let value = expectedRSSI(of: beacon, at: p)
            if value >= profile.sensitivity {
                samples.append(BeaconSample(beaconID: beacon.id, rssi: value))
            }
        }
        return BeaconScan(samples: BeaconScan.sorted(samples))
    }
}

private extension BeaconScan {
    static func sorted(_ samples: [BeaconSample]) -> [BeaconSample] {
        samples.sorted {
            $0.rssi != $1.rssi ? $0.rssi > $1.rssi : $0.beaconID < $1.beaconID
        }
    }
}
