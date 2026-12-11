import Foundation

/// Theia's radio map: the signal strength each beacon is expected to have at every walkable cell.
///
/// Real indoor positioning systems record this map once in a site survey. Here it is predicted from the
/// floor plan with the log-distance path loss model and a loss for each wall cell the signal crosses
/// (see ASSUMPTIONS.md). Matching a scan against the map corrects what plain trilateration cannot:
/// walls make beacons sound further away than they are, which pulls a trilaterated fix off course.
final class RadioMap {
    /// Extra loss, in dB, for a beacon on another floor.
    static let floorLoss = 40.0

    struct Cell {
        let point: GridPoint
        let floorIndex: Int
        /// Expected signal strength of every beacon, in the order of `beaconIDs`.
        let expected: [Double]
    }

    let beaconIDs: [String]
    let cells: [Cell]
    let profile: RadioProfile
    private let beaconFloor: [Int]

    private static var cache: [String: RadioMap] = [:]
    private static let cacheLock = NSLock()

    /// Maps are reused for the same building and radio constants, since building one walks every wall.
    static func shared(for building: Building, profile: RadioProfile) -> RadioMap {
        let key = "\(building.name)|\(building.width)x\(building.height)|\(building.beacons.map(\.id))|"
            + "\(building.areas.count)|\(building.obstacles.count)|\(profile.txPowerAt1m)|\(profile.pathLossExponent)|"
            + "\(profile.metersPerCell)|\(profile.wallLossPerCell)|\(profile.maxWallLoss)"
        cacheLock.lock()
        defer { cacheLock.unlock() }
        if let map = cache[key] { return map }
        let map = RadioMap(building: building, profile: profile)
        cache[key] = map
        return map
    }

    init(building: Building, profile: RadioProfile) {
        self.profile = profile
        let width = max(0, building.width)
        let height = max(0, building.height)
        var walkable = [Bool](repeating: false, count: width * height)
        for y in 0..<height {
            for x in 0..<width where building.isWalkable(GridPoint(x: x, y: y)) {
                walkable[y * width + x] = true
            }
        }
        let floors = building.floors ?? []
        func floorIndex(_ p: GridPoint) -> Int {
            floors.firstIndex { $0.rect.contains(p) } ?? -1
        }

        /// Non-walkable cells crossed by the straight line between two cell centers, endpoints excluded.
        func wallCells(from a: GridPoint, to b: GridPoint) -> Int {
            let ax = Double(a.x)
            let ay = Double(a.y)
            let dx = Double(b.x) - ax
            let dy = Double(b.y) - ay
            let length = (dx * dx + dy * dy).squareRoot()
            let steps = max(1, Int((length / 0.25).rounded(.up)))
            var seen: Set<Int> = []
            for i in 0...steps {
                let t = Double(i) / Double(steps)
                let x = Int((ax + t * dx).rounded())
                let y = Int((ay + t * dy).rounded())
                if (x == a.x && y == a.y) || (x == b.x && y == b.y) { continue }
                let inside = x >= 0 && x < width && y >= 0 && y < height
                if !inside || !walkable[y * width + x] { seen.insert(y * width + x) }
            }
            return seen.count
        }

        let beacons = building.beacons
        beaconIDs = beacons.map(\.id)
        beaconFloor = beacons.map { floorIndex($0.point) }
        var cells: [Cell] = []
        for y in 0..<height {
            for x in 0..<width where walkable[y * width + x] {
                let p = GridPoint(x: x, y: y)
                let floor = floorIndex(p)
                var expected: [Double] = []
                expected.reserveCapacity(beacons.count)
                for (index, beacon) in beacons.enumerated() {
                    let ddx = Double(beacon.point.x - x)
                    let ddy = Double(beacon.point.y - y)
                    let meters = (ddx * ddx + ddy * ddy).squareRoot() * profile.metersPerCell
                    var value = profile.rssi(atMeters: meters)
                    if beaconFloor[index] != floor {
                        // Through a concrete floor: weak, and walls are not traced across floors.
                        value -= Self.floorLoss + profile.maxWallLoss
                    } else {
                        value -= min(profile.maxWallLoss, profile.wallLossPerCell * Double(wallCells(from: beacon.point, to: p)))
                    }
                    expected.append(value)
                }
                cells.append(Cell(point: p, floorIndex: floor, expected: expected))
            }
        }
        self.cells = cells
    }

    struct Match {
        let cell: GridPoint
        /// Weighted mean of the best matching cells, in cell units.
        let point: PlanePoint
        /// Spread of the good matches, in cells.
        let spreadCells: Double
        let floorIndex: Int
    }

    /// The cells whose expected signals best match the filtered scan.
    /// `near` (the last matched cell) keeps the match from jumping across the building on one noisy scan;
    /// a far cell still wins when the signals clearly say so, for example after taking the elevator.
    func match(_ heard: [FilteredBeacon], near last: Match?) -> Match? {
        var index: [String: Int] = [:]
        for (i, id) in beaconIDs.enumerated() { index[id] = i }
        var observed: [(beacon: Int, rssi: Double)] = []
        for item in heard {
            if let i = index[item.beaconID] { observed.append((i, item.rssi)) }
        }
        guard !observed.isEmpty else { return nil }

        // The floor is the one the strongest beacons are on.
        var votes: [Int: Double] = [:]
        for (rank, item) in observed.prefix(3).enumerated() {
            votes[beaconFloor[item.beacon], default: 0] += Double(3 - rank)
        }
        let floor = votes.max { $0.value != $1.value ? $0.value < $1.value : $0.key > $1.key }?.key ?? -1

        let heardSet = Set(observed.map(\.beacon))
        let sigma2 = max(4.0, profile.noiseSigma * profile.noiseSigma)
        // A beacon that should be clearly heard but is missing counts against a cell.
        let missingThreshold = profile.sensitivity + 8
        var scored: [(cell: Cell, cost: Double)] = []
        scored.reserveCapacity(cells.count / 2)
        for cell in cells where cell.floorIndex == floor {
            var cost = 0.0
            for item in observed {
                let d = item.rssi - cell.expected[item.beacon]
                cost += d * d
            }
            for (b, value) in cell.expected.enumerated() where value > missingThreshold && !heardSet.contains(b) {
                let d = value - profile.sensitivity
                cost += d * d
            }
            cost /= sigma2
            if let last, last.floorIndex == floor {
                let previous = last.cell
                // Walking speed: about one cell per scan at most; a gentle pull toward the last match.
                let step = Double(cell.point.manhattan(to: previous))
                if step > 2 { cost += 0.5 * (step - 2) * (step - 2) }
            }
            scored.append((cell, cost))
        }
        guard let best = scored.min(by: { $0.cost != $1.cost ? $0.cost < $1.cost : ($0.cell.point.y, $0.cell.point.x) < ($1.cell.point.y, $1.cell.point.x) }) else {
            return nil
        }
        // Soft average over the near-best cells for a smooth, honest position and its spread.
        var weightSum = 0.0
        var sx = 0.0
        var sy = 0.0
        var good: [(GridPoint, Double)] = []
        for item in scored where item.cost - best.cost < 6 {
            let w = exp(-0.5 * (item.cost - best.cost))
            weightSum += w
            sx += w * Double(item.cell.point.x)
            sy += w * Double(item.cell.point.y)
            good.append((item.cell.point, w))
        }
        let mean = PlanePoint(x: sx / weightSum, y: sy / weightSum)
        var variance = 0.0
        for (p, w) in good {
            let dx = Double(p.x) - mean.x
            let dy = Double(p.y) - mean.y
            variance += w * (dx * dx + dy * dy)
        }
        return Match(
            cell: best.cell.point,
            point: mean,
            spreadCells: (variance / weightSum).squareRoot(),
            floorIndex: floor
        )
    }
}
