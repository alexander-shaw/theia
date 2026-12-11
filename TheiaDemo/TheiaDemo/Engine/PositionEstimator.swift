import Foundation

/// Theia's position estimate from one scan.
struct PositionFix: Equatable {
    /// Continuous estimate in cell units (cell centers are integer coordinates).
    let point: PlanePoint
    /// Nearest walkable cell (map matching).
    let cell: GridPoint
    let uncertaintyCells: Double
    /// What was heard, strongest first.
    let beacons: [FilteredBeacon]
    /// Beacons considered "at" (proximity), nearest first.
    let nearIDs: [String]
    /// Identifiers that are not in the building and were ignored.
    let unknownIDs: [String]
}

/// Turns raw signal strengths into a position fix and a `BeaconReading`.
/// It knows the building and the beacon layout, never the true position.
final class PositionEstimator {
    private let building: Building
    private let filter: RSSIFilter
    private let beaconsByID: [String: Beacon]
    private let walkableCells: [GridPoint]
    private var previousPrimary: String?
    /// Radio map matching (fingerprinting) refines the trilaterated fix; nil uses trilateration alone.
    private let radioMap: RadioMap?
    private var lastMatch: RadioMap.Match?

    private(set) var lastFix: PositionFix?
    private(set) var lastProcessingMillis: Double = 0

    init(building: Building, profile: RadioProfile = .standard, useRadioMap: Bool = true) {
        self.building = building
        self.radioMap = useRadioMap ? RadioMap.shared(for: building, profile: profile) : nil
        self.filter = RSSIFilter(profile: profile)
        var map: [String: Beacon] = [:]
        for beacon in building.beacons { map[beacon.id] = beacon }
        self.beaconsByID = map
        var cells: [GridPoint] = []
        for y in 0..<max(0, building.height) {
            for x in 0..<max(0, building.width) {
                let cell = GridPoint(x: x, y: y)
                if building.isWalkable(cell) { cells.append(cell) }
            }
        }
        self.walkableCells = cells
    }

    func reset() {
        filter.reset()
        lastFix = nil
        previousPrimary = nil
        lastMatch = nil
    }

    /// nil means the scanner is unavailable.
    func process(_ scan: BeaconScan?) -> (reading: BeaconReading, fix: PositionFix?) {
        guard let scan = scan else { return (.unavailable, nil) }
        let start = DispatchTime.now().uptimeNanoseconds
        let output = run(scan)
        let end = DispatchTime.now().uptimeNanoseconds
        lastProcessingMillis = Double(end &- start) / 1_000_000.0
        return output
    }

    private func run(_ scan: BeaconScan) -> (reading: BeaconReading, fix: PositionFix?) {
        var known: [BeaconSample] = []
        var unknownIDs: [String] = []
        for sample in scan.samples {
            if beaconsByID[sample.beaconID] != nil {
                known.append(sample)
            } else if !unknownIDs.contains(sample.beaconID) {
                unknownIDs.append(sample.beaconID)
            }
        }

        let filtered = filter.update(BeaconScan(samples: known))
        if filtered.isEmpty {
            previousPrimary = nil
            if let firstUnknown = unknownIDs.first {
                return (.beacons([firstUnknown]), nil)
            }
            return (.none, nil)
        }

        var anchors: [(point: PlanePoint, distance: Double)] = []
        for item in filtered.prefix(6) {
            guard let beacon = beaconsByID[item.beaconID] else { continue }
            anchors.append((point: PlanePoint(x: Double(beacon.point.x), y: Double(beacon.point.y)),
                            distance: item.distanceCells))
        }
        guard let solution = Trilateration.solve(anchors) else { return (.none, nil) }

        let nearIDs = proximity(filtered)
        previousPrimary = nearIDs.first

        var point = solution.point
        var cell = nearestWalkable(to: solution.point)
        var uncertainty = max(0.3, solution.rmsError)
        if let radioMap, let match = radioMap.match(filtered, near: lastMatch) {
            // Walls weaken signals, so trilateration alone can land rooms away; the radio map knows the walls.
            lastMatch = match
            point = match.point
            cell = match.cell
            uncertainty = max(0.3, match.spreadCells)
        }

        let fix = PositionFix(
            point: point,
            cell: cell,
            uncertaintyCells: uncertainty,
            beacons: filtered,
            nearIDs: nearIDs,
            unknownIDs: unknownIDs
        )
        lastFix = fix
        return (nearIDs.isEmpty ? .none : .beacons(nearIDs), fix)
    }

    private func rounded(_ value: Double) -> Double {
        (value * 100.0).rounded() / 100.0
    }

    private func proximity(_ filtered: [FilteredBeacon]) -> [String] {
        let byDistance = filtered.sorted {
            let a = rounded($0.distanceCells)
            let b = rounded($1.distanceCells)
            return a != b ? a < b : $0.beaconID < $1.beaconID
        }
        var near: [FilteredBeacon] = []
        for item in byDistance {
            guard let beacon = beaconsByID[item.beaconID] else { continue }
            if item.distanceCells <= Double(beacon.radius) + 0.5 { near.append(item) }
        }
        var ids = near.map { $0.beaconID }

        if let previous = previousPrimary,
           let best = byDistance.first,
           let item = byDistance.first(where: { $0.beaconID == previous }),
           let beacon = beaconsByID[previous],
           item.distanceCells <= Double(beacon.radius) + 1.0,
           item.distanceCells - best.distanceCells < 0.5 {
            ids.removeAll { $0 == previous }
            ids.insert(previous, at: 0)
        }
        return ids
    }

    private func nearestWalkable(to point: PlanePoint) -> GridPoint {
        var best: GridPoint?
        var bestDistance = Double.infinity
        for cell in walkableCells {
            let dx = Double(cell.x) - point.x
            let dy = Double(cell.y) - point.y
            let d = dx * dx + dy * dy
            if let current = best {
                if d < bestDistance || (d == bestDistance && (cell.y, cell.x) < (current.y, current.x)) {
                    best = cell
                    bestDistance = d
                }
            } else {
                best = cell
                bestDistance = d
            }
        }
        return best ?? GridPoint(x: Int(point.x.rounded()), y: Int(point.y.rounded()))
    }
}
