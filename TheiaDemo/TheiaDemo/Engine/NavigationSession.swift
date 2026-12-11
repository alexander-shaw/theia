import Foundation

/// Drives a navigation from start to arrival. It receives Theia's estimated location (never the true
/// position) and returns what Theia should say and log.
final class NavigationSession {
    enum State: Equatable {
        case idle
        case findingLocation(destinationID: String)
        case navigating(destinationID: String)
        case arrived(destinationID: String)
        case failed(String)
        case locationLost(destinationID: String)
    }

    enum Output: Equatable {
        case speak(String)
        case log(String)
    }

    /// Live progress along the current instruction, from fine position updates.
    struct Progress: Equatable {
        /// Steps left until the turn (or the destination, for the last instruction).
        let stepsToTurn: Int
        let turn: Turn
        /// Steps walked and total steps since the route was last planned.
        let walked: Int
        let total: Int
        /// How far the fine position is from the route, in steps.
        let offRouteSteps: Int

        var fraction: Double {
            total > 0 ? min(1, max(0, Double(walked) / Double(total))) : 0
        }
    }

    /// The upcoming turn is announced once this many steps before it.
    static let turnWarningSteps = 3
    /// The person counts as off route this many steps from it...
    static let offRouteSteps = 3
    /// ...for this many fine updates in a row.
    static let offRouteUpdates = 3

    static let waitingText = "Finding your current location. Please wait and stay where you are."
    static let lostText = "Location lost. Please stop walking. I will tell you when your location is found."
    static let searchingText = "Searching for your location. Please stay where you are."
    static let idleText = "Where do you want to go? Speak a room name, or browse the room list."

    let building: Building
    private let planner: RoutePlanner
    private var generator: InstructionGenerator
    /// How spoken distances are given. Takes effect from the next instruction.
    var units: DistanceUnit = .steps {
        didSet { generator.units = units }
    }

    private(set) var state: State = .idle
    private(set) var currentInstruction: RouteInstruction?
    private(set) var route: Route?
    /// The known obstacle currently being guided around, if any.
    private(set) var activeObstacle: Obstacle?
    private var announcedObstacleIDs: Set<String> = []
    /// Obstacles whose guidance was already triggered from a fine position.
    private var triggeredObstacleIDs: Set<String> = []
    /// The first instruction of the last plan; used to avoid repeating the same spoken line.
    private var plannedText: String?
    /// Set when fine positions (radio mode) track progress; zone updates then only check for arrival.
    var usesFinePosition = false
    private(set) var progress: Progress?
    private var progressIndex = -1
    private var warnedDecisionPoint: GridPoint?
    private var offRouteCount = 0
    /// Progress advances to the smallest of the last this-many route positions, so a noisy fix cannot jump ahead.
    var fineSmoothing = 1
    private var recentIndices: [Int] = []
    /// Recent distinct fine positions, used to tell which way the person is walking.
    private var recentCells: [GridPoint] = []

    init(building: Building) {
        self.building = building
        self.planner = RoutePlanner(building: building)
        self.generator = InstructionGenerator(building: building)
    }

    /// Cells still to walk, from the current progress along the route to the destination.
    var remainingCells: [GridPoint] {
        guard let route else { return [] }
        return Array(route.cells.dropFirst(max(0, progressIndex + 1)))
    }

    /// Fine position from the positioning pipeline (radio mode). Counts down to the next turn, warns before it,
    /// gives the next direction once the turn is reached, and recalculates when the person leaves the route.
    func positionUpdated(_ cell: GridPoint) -> [Output] {
        guard case .navigating(let destinationID) = state,
              let route,
              let instruction = currentInstruction,
              let start = route.points.first else { return [] }
        if recentCells.last != cell {
            recentCells.append(cell)
            if recentCells.count > 6 { recentCells.removeFirst() }
        }

        // Nearest route position; index -1 is the start, ties go to the further cell.
        var bestIndex = -1
        var bestDistance = cell.manhattan(to: start)
        for (index, routeCell) in route.cells.enumerated() {
            let d = cell.manhattan(to: routeCell)
            if d <= bestDistance {
                bestDistance = d
                bestIndex = index
            }
        }

        if bestDistance >= Self.offRouteSteps {
            offRouteCount += 1
            progress = Progress(
                stepsToTurn: progress?.stepsToTurn ?? 0,
                turn: instruction.turn,
                walked: progress?.walked ?? 0,
                total: route.cells.count,
                offRouteSteps: bestDistance
            )
            guard offRouteCount >= Self.offRouteUpdates else { return [] }
            offRouteCount = 0
            plannedText = nil
            // Which way the person walked off the route: from the nearest route cell to where they are now.
            // This holds however fast the presenter presses keys; the recent-fix heading is the fallback.
            let leftFrom = bestIndex >= 0 ? route.cells[bestIndex] : start
            let heading = Self.dominantDirection(from: leftFrom, to: cell) ?? walkingHeading()
            let replanned = plan(from: cell, destinationID: destinationID, isReplan: true)
            // The new route usually starts back the way the person came: say which way to face first.
            let facing = turnText(from: heading)
            let guided = replanned.map { output -> Output in
                if case .speak(let text) = output, let facing { return .speak("\(facing) \(text)") }
                return output
            }
            return [.log("Off route at (\(cell.x), \(cell.y)): recalculating"), .speak("Off route. Recalculating.")]
                + guided
        }
        offRouteCount = 0

        // Known obstacle: guide around it once the person reaches the place it is announced from.
        for obstacle in building.obstacles
        where !announcedObstacleIDs.contains(obstacle.id) && !triggeredObstacleIDs.contains(obstacle.id) {
            guard let near = building.location(obstacle.nearLocationID),
                  obstacleToAnnounce(near: near.id, route: route) != nil else { continue }
            let nearIndex = route.cells.firstIndex(of: near.point) ?? Int.max
            if cell == near.point || (nearIndex != Int.max && bestIndex > nearIndex) {
                triggeredObstacleIDs.insert(obstacle.id)
                plannedText = nil
                return plan(from: near.point, destinationID: destinationID, isReplan: true, nearLocationID: near.id)
            }
        }

        recentIndices.append(bestIndex)
        if recentIndices.count > max(1, fineSmoothing) {
            recentIndices.removeFirst(recentIndices.count - max(1, fineSmoothing))
        }
        // Progress only moves forward, so one noisy fix cannot send the person back.
        progressIndex = max(progressIndex, recentIndices.min() ?? bestIndex)

        let decisionIndex = instruction.decisionPoint == start
            ? -1
            : (route.cells.firstIndex(of: instruction.decisionPoint) ?? (route.cells.count - 1))
        let stepsToTurn = max(0, decisionIndex - progressIndex)
        progress = Progress(
            stepsToTurn: stepsToTurn,
            turn: instruction.turn,
            walked: progressIndex + 1,
            total: route.cells.count,
            offRouteSteps: bestDistance
        )

        if instruction.turn == .floorChange {
            if progressIndex > decisionIndex {
                // The ride is done: say the new floor and the next direction from here.
                let floorText = building.floor(at: cell).map { "You are on \($0.name)." } ?? ""
                plannedText = nil
                let outputs = plan(from: cell, destinationID: destinationID, isReplan: true)
                return outputs.map { output in
                    if case .speak(let text) = output, !floorText.isEmpty { return .speak("\(floorText) \(text)") }
                    return output
                }
            }
            if stepsToTurn == 0, warnedDecisionPoint != instruction.decisionPoint {
                warnedDecisionPoint = instruction.decisionPoint
                if let ride = building.transitionTarget(from: instruction.decisionPoint),
                   let next = route.cells.dropFirst(max(0, decisionIndex + 1)).first, ride.to == next {
                    return [.speak(generator.rideText(ride.kind, from: instruction.decisionPoint, to: ride.to))]
                }
            }
            return []
        }

        guard instruction.turn == .left || instruction.turn == .right else { return [] }
        if stepsToTurn == 0 {
            // At the turn: plan the rest of the way from here and say the turn with the next direction.
            let turnText = "Turn \(instruction.turn.rawValue) now."
            plannedText = nil
            let outputs = plan(from: instruction.decisionPoint, destinationID: destinationID, isReplan: true)
            return outputs.map { output in
                if case .speak(let text) = output { return .speak("\(turnText) \(text)") }
                return output
            }
        }
        if stepsToTurn <= Self.turnWarningSteps, warnedDecisionPoint != instruction.decisionPoint, activeObstacle == nil {
            warnedDecisionPoint = instruction.decisionPoint
            let steps = units.phrase(steps: stepsToTurn)
            return [.speak("In \(steps), turn \(instruction.turn.rawValue).")]
        }
        return []
    }

    func start(destinationID: String, estimate: LocationEstimate?, hasValidLocation: Bool) -> [Output] {
        clearRoute()
        announcedObstacleIDs = []
        triggeredObstacleIDs = []
        guard building.location(destinationID) != nil else {
            return fail("Unknown destination")
        }
        guard hasValidLocation, let estimate else {
            state = .findingLocation(destinationID: destinationID)
            return [.speak(Self.waitingText)]
        }
        return plan(from: estimate.point, destinationID: destinationID, isReplan: false)
    }

    /// Call on every `.moved` location update.
    func locationChanged(_ estimate: LocationEstimate) -> [Output] {
        switch state {
        case .findingLocation(let destinationID):
            return plan(from: estimate.point, destinationID: destinationID, isReplan: false)
        case .navigating(let destinationID):
            if usesFinePosition {
                // Fine positions track progress and rerouting; a zone change confirms arrival
                // and triggers known-obstacle guidance.
                // Known obstacles are announced from the fine position (see `positionUpdated`).
                if isArrival(destinationID, estimate) { return arrive(destinationID) }
                return []
            }
            return advance(destinationID, estimate, isReplan: true)
        case .locationLost(let destinationID):
            return resume(destinationID, estimate)
        case .idle, .arrived, .failed:
            return []
        }
    }

    /// Call when the beacon signal is lost (FR-05): navigation pauses and the person is told to stop.
    func signalLost() -> [Output] {
        switch state {
        case .navigating(let destinationID), .findingLocation(let destinationID):
            state = .locationLost(destinationID: destinationID)
            return [.log("Navigation paused: location lost"), .speak(Self.lostText)]
        case .idle, .arrived, .failed, .locationLost:
            return []
        }
    }

    /// Call when the beacon signal returns without a new location update.
    func signalRestored(estimate: LocationEstimate?, hasValidLocation: Bool) -> [Output] {
        guard case .locationLost(let destinationID) = state else { return [] }
        if hasValidLocation, let estimate {
            return resume(destinationID, estimate)
        }
        state = .findingLocation(destinationID: destinationID)
        return [.speak(Self.waitingText)]
    }

    func repeatInstruction() -> [Output] {
        switch state {
        case .navigating:
            if let text = currentInstruction?.text { return [.speak(text)] }
            return []
        case .arrived(let destinationID):
            return [.speak(arrivalText(destinationID))]
        case .findingLocation:
            return [.speak(Self.waitingText)]
        case .failed(let message):
            return [.speak("\(message). Choose another destination.")]
        case .locationLost:
            return [.speak(Self.lostText)]
        case .idle:
            return [.speak(Self.idleText)]
        }
    }

    func stop() -> [Output] {
        if state == .idle { return [] }
        clearRoute()
        announcedObstacleIDs = []
        triggeredObstacleIDs = []
        state = .idle
        return [.speak("Navigation stopped.")]
    }

    /// Returns to idle without speaking (used after arrival or failure).
    func reset() {
        clearRoute()
        announcedObstacleIDs = []
        triggeredObstacleIDs = []
        state = .idle
    }

    // MARK: Private

    private func clearRoute() {
        recentCells = []
        route = nil
        currentInstruction = nil
        activeObstacle = nil
        plannedText = nil
        resetProgress()
    }

    /// The grid direction the person has been walking, from recent fine positions; nil when unclear.
    private func walkingHeading() -> GridPoint? {
        guard let last = recentCells.last, let first = recentCells.first else { return nil }
        return Self.dominantDirection(from: first, to: last)
    }

    /// The unit grid step along the larger axis of the move from one cell to another; nil when there is no clear axis.
    private static func dominantDirection(from a: GridPoint, to b: GridPoint) -> GridPoint? {
        let dx = b.x - a.x
        let dy = b.y - a.y
        if abs(dx) > abs(dy) { return GridPoint(x: dx > 0 ? 1 : -1, y: 0) }
        if abs(dy) > abs(dx) { return GridPoint(x: 0, y: dy > 0 ? 1 : -1) }
        return nil
    }

    /// "Turn around." or "Turn left." when the current route starts in another direction than the person walks.
    private func turnText(from heading: GridPoint?) -> String? {
        guard let heading, let route, let start = route.points.first, let next = route.cells.first,
              next.manhattan(to: start) == 1 else { return nil }
        let direction = GridPoint(x: next.x - start.x, y: next.y - start.y)
        if direction == heading { return nil }
        if direction == GridPoint(x: -heading.x, y: -heading.y) { return "Turn around." }
        // On the grid y grows southward, so the right of north (0, -1) is east (1, 0).
        if direction == GridPoint(x: -heading.y, y: heading.x) { return "Turn right." }
        return "Turn left."
    }

    private func resetProgress() {
        progress = nil
        progressIndex = -1
        offRouteCount = 0
        recentIndices = []
    }

    private func isArrival(_ destinationID: String, _ estimate: LocationEstimate) -> Bool {
        estimate.locationID == destinationID || estimate.point == building.location(destinationID)?.point
    }

    /// Handles an estimate while navigating: arrival check, otherwise (re)plan from the estimate.
    private func advance(_ destinationID: String, _ estimate: LocationEstimate, isReplan: Bool) -> [Output] {
        if isArrival(destinationID, estimate) {
            return arrive(destinationID)
        }
        return plan(
            from: estimate.point,
            destinationID: destinationID,
            isReplan: isReplan,
            nearLocationID: estimate.locationID
        )
    }

    private func resume(_ destinationID: String, _ estimate: LocationEstimate) -> [Output] {
        state = .navigating(destinationID: destinationID)
        plannedText = nil
        let prefix: [Output] = [
            .log("Location restored, navigation resumed"),
            .speak("Location found. Resuming navigation."),
        ]
        return prefix + advance(destinationID, estimate, isReplan: true)
    }

    private func name(of id: String) -> String {
        building.location(id)?.name ?? id
    }

    private func arrivalText(_ destinationID: String) -> String {
        "You have arrived at \(name(of: destinationID))."
    }

    private func arrive(_ destinationID: String) -> [Output] {
        clearRoute()
        state = .arrived(destinationID: destinationID)
        return [.log("Arrived at \(name(of: destinationID))"), .speak(arrivalText(destinationID))]
    }

    private func fail(_ message: String) -> [Output] {
        clearRoute()
        state = .failed(message)
        return [.log("Navigation failed: \(message)"), .speak("\(message). Choose another destination.")]
    }

    /// The unannounced obstacle near this location that the route passes right beside, if any.
    private func obstacleToAnnounce(near locationID: String?, route: Route) -> Obstacle? {
        guard let locationID else { return nil }
        return building.obstacles.first { obstacle in
            obstacle.nearLocationID == locationID
                && !announcedObstacleIDs.contains(obstacle.id)
                && route.cells.contains { $0.manhattan(to: obstacle.point) == 1 }
        }
    }

    private func plan(
        from point: GridPoint,
        destinationID: String,
        isReplan: Bool,
        nearLocationID: String? = nil
    ) -> [Output] {
        switch planner.plan(from: point, to: destinationID) {
        case .route(let newRoute):
            let list = generator.instructions(for: newRoute)
            guard let first = list.first else { return arrive(destinationID) }
            if isReplan, first.text == plannedText {
                if newRoute != route { resetProgress() }
                route = newRoute
                return []
            }
            state = .navigating(destinationID: destinationID)
            if newRoute != route { resetProgress() }
            route = newRoute
            plannedText = first.text
            if let obstacle = obstacleToAnnounce(near: nearLocationID, route: newRoute) {
                announcedObstacleIDs.insert(obstacle.id)
                activeObstacle = obstacle
                let text = (first.turn == .left || first.turn == .right)
                    ? "\(obstacle.guidance) Then turn \(first.turn.rawValue)."
                    : obstacle.guidance
                currentInstruction = RouteInstruction(
                    steps: first.steps,
                    turn: first.turn,
                    decisionPoint: first.decisionPoint,
                    text: text
                )
                return [.log("Obstacle ahead: \(obstacle.name) (simulated)"), .speak(text)]
            }
            activeObstacle = nil
            currentInstruction = first
            var outputs: [Output] = []
            if !isReplan {
                let summary = list.map(\.text).joined(separator: " ")
                outputs.append(.log("Route to \(name(of: destinationID)): \(summary) (\(newRoute.totalSteps) steps)"))
            }
            outputs.append(.speak(first.text))
            return outputs
        case .alreadyThere:
            return arrive(destinationID)
        case .noRoute(let message):
            return fail(message)
        case .unknownDestination:
            return fail("Unknown destination")
        }
    }
}

extension NavigationSession.State {
    var isNavigating: Bool {
        if case .navigating = self { return true }
        return false
    }
}
