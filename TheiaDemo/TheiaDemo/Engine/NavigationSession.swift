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
    }

    enum Output: Equatable {
        case speak(String)
        case log(String)
    }

    static let waitingText = "Finding your current location. Please wait and stay where you are."
    static let idleText = "Where do you want to go? Speak a room name, or browse the room list."

    let building: Building
    private let planner: RoutePlanner
    private let generator: InstructionGenerator

    private(set) var state: State = .idle
    private(set) var currentInstruction: RouteInstruction?
    private(set) var route: Route?

    init(building: Building) {
        self.building = building
        self.planner = RoutePlanner(building: building)
        self.generator = InstructionGenerator(building: building)
    }

    /// Cells still to walk, from the last planned position to the destination.
    var remainingCells: [GridPoint] {
        route?.cells ?? []
    }

    func start(destinationID: String, estimate: LocationEstimate?, hasValidLocation: Bool) -> [Output] {
        clearRoute()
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
            if estimate.locationID == destinationID
                || estimate.point == building.location(destinationID)?.point {
                return arrive(destinationID)
            }
            return plan(from: estimate.point, destinationID: destinationID, isReplan: true)
        case .idle, .arrived, .failed:
            return []
        }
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
        case .idle:
            return [.speak(Self.idleText)]
        }
    }

    func stop() -> [Output] {
        if state == .idle { return [] }
        clearRoute()
        state = .idle
        return [.speak("Navigation stopped.")]
    }

    /// Returns to idle without speaking (used after arrival or failure).
    func reset() {
        clearRoute()
        state = .idle
    }

    // MARK: Private

    private func clearRoute() {
        route = nil
        currentInstruction = nil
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

    private func plan(from point: GridPoint, destinationID: String, isReplan: Bool) -> [Output] {
        switch planner.plan(from: point, to: destinationID) {
        case .route(let newRoute):
            let list = generator.instructions(for: newRoute)
            guard let first = list.first else { return arrive(destinationID) }
            if isReplan, first.text == currentInstruction?.text {
                route = newRoute
                return []
            }
            state = .navigating(destinationID: destinationID)
            route = newRoute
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
