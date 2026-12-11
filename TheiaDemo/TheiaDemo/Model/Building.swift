import Foundation

/// A cell on the floor grid. x grows to the right, y grows down. One cell is one walking step.
struct GridPoint: Codable, Hashable {
    var x: Int
    var y: Int

    func manhattan(to other: GridPoint) -> Int {
        abs(x - other.x) + abs(y - other.y)
    }

    static func + (lhs: GridPoint, rhs: GridPoint) -> GridPoint {
        GridPoint(x: lhs.x + rhs.x, y: lhs.y + rhs.y)
    }

    /// Up, down, left and right neighbors.
    var neighbors4: [GridPoint] {
        [
            GridPoint(x: x, y: y - 1),
            GridPoint(x: x, y: y + 1),
            GridPoint(x: x - 1, y: y),
            GridPoint(x: x + 1, y: y)
        ]
    }
}

struct GridRect: Codable, Hashable {
    var x: Int
    var y: Int
    var width: Int
    var height: Int

    func contains(_ p: GridPoint) -> Bool {
        p.x >= x && p.x < x + width && p.y >= y && p.y < y + height
    }

    var points: [GridPoint] {
        var result: [GridPoint] = []
        for row in y..<max(y, y + height) {
            for column in x..<max(x, x + width) {
                result.append(GridPoint(x: column, y: row))
            }
        }
        return result
    }
}

/// A walkable region of the floor plan.
struct Area: Codable, Hashable {
    enum Kind: String, Codable {
        case hallway, room, door, lobby
    }

    let id: String
    let kind: Kind
    let rect: GridRect
}

/// A named place. Aliases are spoken forms used later for voice matching.
struct Location: Codable, Hashable, Identifiable {
    enum Kind: String, Codable {
        case room, junction, entrance, amenity
    }

    let id: String
    let name: String
    let kind: Kind
    let point: GridPoint
    let isDestination: Bool
    let aliases: [String]
}

/// An undirected link between two locations. Without a kind it is an axis-aligned straight hallway segment.
/// With a kind it is an elevator or staircase between floors: no cells are walked, the ride has a fixed cost.
struct Connection: Codable, Hashable {
    enum Kind: String, Codable {
        case elevator, stairs

        /// Route cost in steps. The elevator is preferred when both are about as far.
        var cost: Int {
            switch self {
            case .elevator: return 8
            case .stairs: return 12
            }
        }
    }

    let from: String
    let to: String
    var kind: Kind? = nil
}

/// One floor of the building: its own region of the grid. Floors never share walkable cells.
struct Floor: Codable, Hashable, Identifiable {
    let id: String
    let name: String
    /// Higher is further up.
    let level: Int
    let rect: GridRect
}

/// A cell is in range of a beacon when its Manhattan distance is at most `radius`.
struct Beacon: Codable, Hashable, Identifiable {
    let id: String
    let point: GridPoint
    let radius: Int
    let locationID: String?
}

/// A known, static obstacle. Its cell is not walkable.
struct Obstacle: Codable, Hashable, Identifiable {
    let id: String
    let name: String
    let point: GridPoint
    let nearLocationID: String
    let guidance: String
}

struct Building: Codable, Equatable {
    let name: String
    let width: Int
    let height: Int
    let areas: [Area]
    let locations: [Location]
    let connections: [Connection]
    let beacons: [Beacon]
    let obstacles: [Obstacle]
    /// Floors, when the building has more than one. nil means the whole grid is one floor.
    var floors: [Floor]? = nil

    func location(_ id: String) -> Location? {
        locations.first { $0.id == id }
    }

    var destinations: [Location] {
        locations.filter { $0.isDestination }.sorted { $0.name < $1.name }
    }

    func neighbors(of id: String) -> [String] {
        var result: [String] = []
        for connection in connections {
            if connection.from == id {
                result.append(connection.to)
            } else if connection.to == id {
                result.append(connection.from)
            }
        }
        return result
    }

    /// Steps along the straight segment between two connected locations, or nil if not connected.
    /// An elevator or stairs link returns its fixed cost.
    func length(from: String, to: String) -> Int? {
        guard let connection = connections.first(where: {
            ($0.from == from && $0.to == to) || ($0.from == to && $0.to == from)
        }), let a = location(from), let b = location(to) else { return nil }
        if let kind = connection.kind { return kind.cost }
        return a.point.manhattan(to: b.point)
    }

    /// The elevator or stairs link between two locations, if there is one.
    func transition(between a: String, and b: String) -> Connection? {
        connections.first {
            $0.kind != nil && (($0.from == a && $0.to == b) || ($0.from == b && $0.to == a))
        }
    }

    /// Where an elevator or stairs at this cell leads (the other end's cell), if the cell is one.
    func transitionTarget(from p: GridPoint) -> (kind: Connection.Kind, to: GridPoint)? {
        guard let here = locations.first(where: { $0.point == p }) else { return nil }
        for connection in connections {
            guard let kind = connection.kind else { continue }
            let otherID: String
            if connection.from == here.id {
                otherID = connection.to
            } else if connection.to == here.id {
                otherID = connection.from
            } else {
                continue
            }
            if let other = location(otherID) { return (kind, other.point) }
        }
        return nil
    }

    /// The floor a cell is on, or nil for a single-floor building.
    func floor(at p: GridPoint) -> Floor? {
        floors?.first { $0.rect.contains(p) }
    }

    /// The part of the grid to draw for a cell: its floor, or the whole grid.
    func viewport(for p: GridPoint) -> GridRect {
        floor(at: p)?.rect ?? GridRect(x: 0, y: 0, width: width, height: height)
    }

    func isWalkable(_ p: GridPoint) -> Bool {
        guard p.x >= 0, p.x < width, p.y >= 0, p.y < height else { return false }
        if obstacles.contains(where: { $0.point == p }) { return false }
        return areas.contains { $0.rect.contains(p) }
    }

    /// The straight cells between two points, inclusive. Empty when the points are not axis-aligned.
    func cells(from: GridPoint, to: GridPoint) -> [GridPoint] {
        if from.x == to.x {
            let step = to.y >= from.y ? 1 : -1
            return stride(from: from.y, through: to.y, by: step).map { GridPoint(x: from.x, y: $0) }
        }
        if from.y == to.y {
            let step = to.x >= from.x ? 1 : -1
            return stride(from: from.x, through: to.x, by: step).map { GridPoint(x: $0, y: from.y) }
        }
        return []
    }

    /// Beacons whose range covers the point, nearest first, ties broken by id.
    func beacons(inRangeOf p: GridPoint) -> [Beacon] {
        beacons
            .filter { $0.point.manhattan(to: p) <= $0.radius }
            .sorted {
                let da = $0.point.manhattan(to: p)
                let db = $1.point.manhattan(to: p)
                return da != db ? da < db : $0.id < $1.id
            }
    }

    /// Human-readable problems in the data. An empty array means the building is consistent.
    func validate() -> [String] {
        var problems: [String] = []

        problems += duplicates(locations.map(\.id), label: "location")
        problems += duplicates(beacons.map(\.id), label: "beacon")
        problems += duplicates(obstacles.map(\.id), label: "obstacle")

        let locationIDs = Set(locations.map(\.id))
        var validEdges: [Connection] = []

        for connection in connections {
            let label = "Connection \(connection.from)-\(connection.to)"
            if connection.kind != nil {
                // Elevator or stairs: a link between floors, not a walked segment.
                if location(connection.from) == nil { problems.append("\(label): unknown location \(connection.from)") }
                if location(connection.to) == nil { problems.append("\(label): unknown location \(connection.to)") }
                if location(connection.from) != nil, location(connection.to) != nil { validEdges.append(connection) }
                continue
            }
            guard let a = location(connection.from), let b = location(connection.to) else {
                if !locationIDs.contains(connection.from) {
                    problems.append("\(label): unknown location \(connection.from)")
                }
                if !locationIDs.contains(connection.to) {
                    problems.append("\(label): unknown location \(connection.to)")
                }
                continue
            }
            if a.point == b.point {
                problems.append("\(label): zero length")
                continue
            }
            if a.point.x != b.point.x && a.point.y != b.point.y {
                problems.append("\(label): not axis-aligned")
                continue
            }
            validEdges.append(connection)
            for cell in cells(from: a.point, to: b.point) where !isWalkable(cell) {
                problems.append("\(label): cell (\(cell.x),\(cell.y)) is not walkable")
            }
        }

        for loc in locations where !isWalkable(loc.point) {
            problems.append("Location \(loc.id) at (\(loc.point.x),\(loc.point.y)) is not on a walkable cell")
        }

        for beacon in beacons {
            if !isWalkable(beacon.point) {
                problems.append("Beacon \(beacon.id) at (\(beacon.point.x),\(beacon.point.y)) is not on a walkable cell")
            }
            if let locationID = beacon.locationID, !locationIDs.contains(locationID) {
                problems.append("Beacon \(beacon.id): unknown location \(locationID)")
            }
        }

        for obstacle in obstacles {
            if !locationIDs.contains(obstacle.nearLocationID) {
                problems.append("Obstacle \(obstacle.id): unknown location \(obstacle.nearLocationID)")
            }
            if areas.contains(where: { $0.rect.contains(obstacle.point) }) == false {
                problems.append("Obstacle \(obstacle.id) is outside every area")
            }
        }

        if let first = locations.first {
            var seen: Set<String> = [first.id]
            var queue: [String] = [first.id]
            while !queue.isEmpty {
                let current = queue.removeFirst()
                for edge in validEdges {
                    let next: String
                    if edge.from == current {
                        next = edge.to
                    } else if edge.to == current {
                        next = edge.from
                    } else {
                        continue
                    }
                    if seen.insert(next).inserted { queue.append(next) }
                }
            }
            for loc in locations where !seen.contains(loc.id) {
                problems.append("Location \(loc.id) is not connected to \(first.id)")
            }
        }

        return problems
    }

    private func duplicates(_ ids: [String], label: String) -> [String] {
        var seen: Set<String> = []
        var reported: Set<String> = []
        var problems: [String] = []
        for id in ids {
            if !seen.insert(id).inserted && reported.insert(id).inserted {
                problems.append("Duplicate \(label) id \(id)")
            }
        }
        return problems
    }
}
