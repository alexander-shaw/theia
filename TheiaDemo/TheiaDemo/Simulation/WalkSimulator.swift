import Foundation
import Combine

/// Moves the simulated person around the building. `position` is the TRUE position:
/// only the presenter view and the simulation itself may read it. Theia never does.
@MainActor
final class WalkSimulator: ObservableObject {
    enum Direction: String, CaseIterable {
        case north, south, east, west

        /// north is up, which is y - 1 on the grid.
        var delta: GridPoint {
            switch self {
            case .north: return GridPoint(x: 0, y: -1)
            case .south: return GridPoint(x: 0, y: 1)
            case .east: return GridPoint(x: 1, y: 0)
            case .west: return GridPoint(x: -1, y: 0)
            }
        }
    }

    /// Seconds between automatic steps.
    static let autoWalkInterval: TimeInterval = 0.8

    let building: Building
    let log: EventLog

    @Published private(set) var position: GridPoint
    @Published private(set) var heading: Direction = .north
    @Published private(set) var autoPath: [GridPoint] = []
    @Published private(set) var isAutoWalking = false
    @Published private(set) var stepCount = 0

    /// Called after every position change (successful move or reset).
    var onStep: ((GridPoint) -> Void)?

    private var timer: Timer?

    init(building: Building, log: EventLog, start: String = "entrance") {
        self.building = building
        self.log = log
        self.position = building.location(start)?.point
            ?? building.locations.first?.point
            ?? GridPoint(x: 0, y: 0)
    }

    // MARK: Manual walking

    @discardableResult
    func move(_ direction: Direction) -> Bool {
        heading = direction
        let target = position + direction.delta
        guard building.isWalkable(target) else {
            log.record(.user, "Blocked: wall or obstacle to the \(direction.rawValue)")
            return false
        }
        position = target
        stepCount += 1
        log.record(.user, "Walked \(direction.rawValue) to (\(target.x), \(target.y))")
        onStep?(target)
        return true
    }

    /// Rides the elevator or takes the stairs when the person stands at one, arriving at the other floor.
    @discardableResult
    func ride() -> Bool {
        guard let target = building.transitionTarget(from: position) else {
            log.record(.user, "No elevator or stairs here")
            return false
        }
        position = target.to
        stepCount += 1
        let floor = building.floor(at: target.to)?.name ?? "the other floor"
        let what = target.kind == .elevator ? "elevator" : "stairs"
        log.record(.user, "Took the \(what) to \(floor), now at (\(target.to.x), \(target.to.y))")
        onStep?(target.to)
        return true
    }

    func reset(to locationID: String) {
        guard let location = building.location(locationID) else { return }
        stopTimer()
        autoPath = []
        isAutoWalking = false
        stepCount = 0
        position = location.point
        log.record(.system, "Reset person to \(location.name)")
        onStep?(position)
    }

    // MARK: Auto walking

    func setAutoPath(_ cells: [GridPoint]) {
        var path = cells
        if path.first == position { path.removeFirst() }
        autoPath = path
    }

    /// Takes the next cell of the auto path. Returns false when the path is empty or blocked.
    @discardableResult
    func stepAlongPath() -> Bool {
        guard let next = autoPath.first else {
            stopAutoWalking()
            return false
        }
        if let target = building.transitionTarget(from: position), target.to == next {
            ride()
            autoPath.removeFirst()
            if autoPath.isEmpty, isAutoWalking {
                log.record(.system, "Auto-walk finished")
                stopAutoWalking()
            }
            return true
        }
        let dx = next.x - position.x
        let dy = next.y - position.y
        guard let direction = Direction.allCases.first(where: { $0.delta == GridPoint(x: dx, y: dy) }) else {
            autoPath = []
            stopAutoWalking()
            return false
        }
        guard move(direction) else {
            stopAutoWalking()
            return false
        }
        autoPath.removeFirst()
        if autoPath.isEmpty, isAutoWalking {
            log.record(.system, "Auto-walk finished")
            stopAutoWalking()
        }
        return true
    }

    func start() {
        guard !isAutoWalking else { return }
        guard !autoPath.isEmpty else {
            log.record(.system, "Auto-walk: no route selected")
            return
        }
        isAutoWalking = true
        log.record(.system, "Auto-walk started")
        timer = Timer.scheduledTimer(withTimeInterval: Self.autoWalkInterval, repeats: true) { [weak self] firedTimer in
            guard let self else {
                firedTimer.invalidate()
                return
            }
            Task { @MainActor in
                self.timerFired()
            }
        }
    }

    func pause() {
        guard isAutoWalking else { return }
        stopAutoWalking()
        log.record(.system, "Auto-walk paused")
    }

    private func timerFired() {
        guard isAutoWalking else { return }
        stepAlongPath()
    }

    private func stopAutoWalking() {
        isAutoWalking = false
        stopTimer()
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: Presenter convenience

    /// Shortest walkable cell path from the current position to a location, excluding the start.
    /// A presenter convenience for auto-walk, not Theia's routing. Empty when unreachable.
    func demoPath(to locationID: String) -> [GridPoint] {
        guard let goal = building.location(locationID)?.point, goal != position else { return [] }
        var parent: [GridPoint: GridPoint] = [:]
        var visited: Set<GridPoint> = [position]
        var queue: [GridPoint] = [position]
        var head = 0
        while head < queue.count {
            let current = queue[head]
            head += 1
            if current == goal { break }
            var options = current.neighbors4.filter { building.isWalkable($0) }
            if let ride = building.transitionTarget(from: current) { options.append(ride.to) }
            for next in options where !visited.contains(next) {
                visited.insert(next)
                parent[next] = current
                queue.append(next)
            }
        }
        guard visited.contains(goal) else { return [] }
        var path: [GridPoint] = []
        var cursor = goal
        while cursor != position {
            path.append(cursor)
            guard let previous = parent[cursor] else { return [] }
            cursor = previous
        }
        return path.reversed()
    }
}
