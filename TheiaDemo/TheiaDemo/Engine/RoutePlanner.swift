import Foundation

/// A planned walk. `points` are the decision points (start, then each location on the way);
/// `cells` are every grid cell from the start to the destination, excluding the start.
struct Route: Equatable {
    let nodeIDs: [String]
    let points: [GridPoint]
    let cells: [GridPoint]
    let totalSteps: Int
    let destinationID: String
    /// Elevator or stairs rides, keyed by the index in `points` of the point the ride arrives at.
    /// `cells` jumps straight from one end of a ride to the other.
    var rides: [Int: Connection.Kind] = [:]
}

enum RouteResult: Equatable {
    case route(Route)
    case alreadyThere
    case noRoute(String)
    case unknownDestination(String)
}

/// Shortest-path routing over the building's location graph (edge weight = steps along the segment,
/// or the fixed cost of an elevator or stairs ride). A start inside a room or another open area, off the
/// hallway graph, first walks the shortest way through walkable cells to the nearest point on the graph.
struct RoutePlanner {
    let building: Building

    private static let virtualStart = "#start"
    typealias Edges = [String: [(to: String, weight: Int)]]

    func plan(from start: GridPoint, to destinationID: String) -> RouteResult {
        guard let destination = building.location(destinationID) else {
            return .unknownDestination(destinationID)
        }
        if start == destination.point { return .alreadyThere }

        var edges = graphEdges()
        if let location = building.locations.first(where: { $0.point == start }) {
            return shortest(from: location.id, start: start, edges: edges, destination: destination)
        }
        if let segment = segmentContaining(start) {
            let (a, b) = segment
            edges[Self.virtualStart] = [
                (a.id, a.point.manhattan(to: start)),
                (b.id, b.point.manhattan(to: start))
            ]
            return shortest(from: Self.virtualStart, start: start, edges: edges, destination: destination)
        }
        if let lead = pathToGraph(from: start) {
            return plan(leadingIn: lead, from: start, destination: destination)
        }
        return .noRoute("Current location is not on a known path")
    }

    // MARK: Graph

    private func graphEdges() -> Edges {
        var edges: Edges = [:]
        for connection in building.connections {
            guard let weight = building.length(from: connection.from, to: connection.to) else { continue }
            edges[connection.from, default: []].append((connection.to, weight))
            edges[connection.to, default: []].append((connection.from, weight))
        }
        return edges
    }

    private func shortest(from startNode: String, start: GridPoint, edges: Edges, destination: Location) -> RouteResult {
        let destinationID = destination.id

        // Dijkstra.
        var distance: [String: Int] = [startNode: 0]
        var previous: [String: String] = [:]
        var unvisited: Set<String> = [startNode]
        var done: Set<String> = []
        while let current = unvisited.filter({ !done.contains($0) }).min(by: {
            let da = distance[$0] ?? Int.max
            let db = distance[$1] ?? Int.max
            return da != db ? da < db : $0 < $1
        }) {
            unvisited.remove(current)
            done.insert(current)
            if current == destinationID { break }
            let base = distance[current] ?? 0
            for edge in edges[current] ?? [] where !done.contains(edge.to) {
                let candidate = base + edge.weight
                if candidate < (distance[edge.to] ?? Int.max) {
                    distance[edge.to] = candidate
                    previous[edge.to] = current
                    unvisited.insert(edge.to)
                }
            }
        }

        guard distance[destinationID] != nil else {
            return .noRoute("No route to \(destination.name)")
        }

        var nodeIDs: [String] = []
        var cursor: String? = destinationID
        while let node = cursor {
            if node != Self.virtualStart { nodeIDs.append(node) }
            cursor = previous[node]
        }
        nodeIDs.reverse()

        var points: [GridPoint] = [start]
        var rides: [Int: Connection.Kind] = [:]
        var lastID: String? = startNode == Self.virtualStart ? nil : startNode
        for id in nodeIDs {
            guard let point = building.location(id)?.point else { continue }
            let ride = lastID.flatMap { building.transition(between: $0, and: id)?.kind }
            if point != points.last {
                points.append(point)
                if let ride { rides[points.count - 1] = ride }
            }
            lastID = id
        }

        var cells: [GridPoint] = []
        for index in 1..<points.count {
            if rides[index] != nil {
                cells.append(points[index])
            } else {
                cells.append(contentsOf: building.cells(from: points[index - 1], to: points[index]).dropFirst())
            }
        }

        return .route(Route(
            nodeIDs: nodeIDs,
            points: points,
            cells: cells,
            totalSteps: cells.count,
            destinationID: destinationID,
            rides: rides
        ))
    }

    // MARK: Off the graph

    /// Whether a cell is a location or lies on a hallway segment.
    private func isOnGraph(_ p: GridPoint) -> Bool {
        building.locations.contains { $0.point == p } || segmentContaining(p) != nil
    }

    /// Shortest walkable path (excluding the start) to the nearest cell on the graph, or nil.
    private func pathToGraph(from start: GridPoint) -> [GridPoint]? {
        guard building.isWalkable(start) else { return nil }
        var parent: [GridPoint: GridPoint] = [:]
        var visited: Set<GridPoint> = [start]
        var queue: [GridPoint] = [start]
        var head = 0
        while head < queue.count {
            let current = queue[head]
            head += 1
            if current != start, isOnGraph(current) {
                var path: [GridPoint] = []
                var cursor = current
                while cursor != start {
                    path.append(cursor)
                    guard let back = parent[cursor] else { return nil }
                    cursor = back
                }
                return path.reversed()
            }
            for next in current.neighbors4 where building.isWalkable(next) && !visited.contains(next) {
                visited.insert(next)
                parent[next] = current
                queue.append(next)
            }
        }
        return nil
    }

    /// A route that first walks `lead` (cells from `start` to the graph), then continues on the graph.
    private func plan(leadingIn lead: [GridPoint], from start: GridPoint, destination: Location) -> RouteResult {
        guard let entry = lead.last else { return .noRoute("Current location is not on a known path") }

        // Corners of the lead-in walk, so every segment stays straight.
        var leadPoints: [GridPoint] = [start]
        var previous = start
        var heading: GridPoint?
        for cell in lead {
            let step = GridPoint(x: cell.x - previous.x, y: cell.y - previous.y)
            if let heading, heading != step { leadPoints.append(previous) }
            heading = step
            previous = cell
        }
        leadPoints.append(entry)

        // The destination itself may be on the lead-in walk (for example, right outside the room).
        if let hit = lead.firstIndex(of: destination.point) {
            let cells = Array(lead.prefix(hit + 1))
            var points: [GridPoint] = [start]
            var last = start
            var dir: GridPoint?
            for cell in cells {
                let step = GridPoint(x: cell.x - last.x, y: cell.y - last.y)
                if let dir, dir != step { points.append(last) }
                dir = step
                last = cell
            }
            points.append(destination.point)
            return .route(Route(
                nodeIDs: [destination.id],
                points: points,
                cells: cells,
                totalSteps: cells.count,
                destinationID: destination.id
            ))
        }

        switch plan(from: entry, to: destination.id) {
        case .route(let rest):
            let points = leadPoints + rest.points.dropFirst()
            var rides: [Int: Connection.Kind] = [:]
            let shift = leadPoints.count - 1
            for (index, kind) in rest.rides { rides[index + shift] = kind }
            let cells = lead + rest.cells
            return .route(Route(
                nodeIDs: rest.nodeIDs,
                points: points,
                cells: cells,
                totalSteps: cells.count,
                destinationID: destination.id,
                rides: rides
            ))
        case .alreadyThere:
            return .route(Route(
                nodeIDs: [destination.id],
                points: leadPoints,
                cells: lead,
                totalSteps: lead.count,
                destinationID: destination.id
            ))
        case .noRoute(let message):
            return .noRoute(message)
        case .unknownDestination(let id):
            return .unknownDestination(id)
        }
    }

    /// The hallway connection whose straight segment passes through the point, with its two end locations.
    private func segmentContaining(_ p: GridPoint) -> (Location, Location)? {
        for connection in building.connections where connection.kind == nil {
            guard let a = building.location(connection.from), let b = building.location(connection.to) else { continue }
            let onVertical = a.point.x == b.point.x && p.x == a.point.x
                && p.y >= min(a.point.y, b.point.y) && p.y <= max(a.point.y, b.point.y)
            let onHorizontal = a.point.y == b.point.y && p.y == a.point.y
                && p.x >= min(a.point.x, b.point.x) && p.x <= max(a.point.x, b.point.x)
            if onVertical || onHorizontal { return (a, b) }
        }
        return nil
    }
}
