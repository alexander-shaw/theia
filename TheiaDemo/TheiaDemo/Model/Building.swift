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

/// An undirected, axis-aligned straight hallway segment between two locations.
struct Connection: Codable, Hashable {
    let from: String
    let to: String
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
    func length(from: String, to: String) -> Int? {
        let connected = connections.contains {
            ($0.from == from && $0.to == to) || ($0.from == to && $0.to == from)
        }
        guard connected, let a = location(from), let b = location(to) else { return nil }
        return a.point.manhattan(to: b.point)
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
