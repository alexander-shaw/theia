import Foundation

/// A planned walk. `points` are the decision points (start, then each location on the way);
/// `cells` are every grid cell from the start to the destination, excluding the start.
struct Route: Equatable {
    let nodeIDs: [String]
    let points: [GridPoint]
    let cells: [GridPoint]
    let totalSteps: Int
    let destinationID: String
}

enum RouteResult: Equatable {
    case route(Route)
    case alreadyThere
    case noRoute(String)
    case unknownDestination(String)
}

/// Shortest-path routing over the building's location graph (edge weight = steps along the segment).
struct RoutePlanner {
    let building: Building

    private static let virtualStart = "#start"

    func plan(from start: GridPoint, to destinationID: String) -> RouteResult {
        guard let destination = building.location(destinationID) else {
            return .unknownDestination(destinationID)
        }
        if start == destination.point { return .alreadyThere }

        // Weighted adjacency over location ids, plus an optional virtual start node.
        var edges: [String: [(to: String, weight: Int)]] = [:]
        for connection in building.connections {
            guard let weight = building.length(from: connection.from, to: connection.to) else { continue }
            edges[connection.from, default: []].append((connection.to, weight))
            edges[connection.to, default: []].append((connection.from, weight))
        }

        let startNode: String
        if let location = building.locations.first(where: { $0.point == start }) {
            startNode = location.id
        } else if let segment = segmentContaining(start) {
            let (a, b) = segment
            startNode = Self.virtualStart
            edges[startNode] = [
                (a.id, a.point.manhattan(to: start)),
                (b.id, b.point.manhattan(to: start))
            ]
        } else {
            return .noRoute("Current location is not on a known path")
        }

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
        for id in nodeIDs {
            guard let point = building.location(id)?.point else { continue }
            if point != points.last { points.append(point) }
        }

        var cells: [GridPoint] = []
        for index in 1..<points.count {
            let segment = building.cells(from: points[index - 1], to: points[index])
            cells.append(contentsOf: segment.dropFirst())
        }

        return .route(Route(
            nodeIDs: nodeIDs,
            points: points,
            cells: cells,
            totalSteps: cells.count,
            destinationID: destinationID
        ))
    }

    /// The connection whose straight segment passes through the point, with its two end locations.
    private func segmentContaining(_ p: GridPoint) -> (Location, Location)? {
        for connection in building.connections {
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
