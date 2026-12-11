import Foundation

enum Turn: String, Equatable {
    case left, right, straight, arrive
    /// Take an elevator or stairs to another floor at the decision point.
    case floorChange
}

struct RouteInstruction: Equatable {
    let steps: Int
    let turn: Turn
    let decisionPoint: GridPoint
    let text: String
}

/// Turns a route into spoken-style instructions: straight runs ending in a turn, elevator or stairs
/// rides between floors, then the arrival.
struct InstructionGenerator {
    let building: Building
    /// How distances are spoken (the user's setting).
    var units: DistanceUnit = .steps

    private struct Run {
        var heading: GridPoint
        var steps: Int
        var end: GridPoint
        var throughDoor: Bool
    }

    private enum Leg {
        case walk(Run)
        /// An elevator or stairs ride from one cell to another.
        case ride(Connection.Kind, from: GridPoint, to: GridPoint)
    }

    private func isDoor(_ cell: GridPoint) -> Bool {
        building.areas.contains { $0.kind == .door && $0.rect.contains(cell) }
    }

    func instructions(for route: Route) -> [RouteInstruction] {
        var legs: [Leg] = []
        for index in 1..<max(1, route.points.count) {
            let from = route.points[index - 1]
            let to = route.points[index]
            if let kind = route.rides[index] {
                legs.append(.ride(kind, from: from, to: to))
                continue
            }
            let length = from.manhattan(to: to)
            guard length > 0 else { continue }
            let heading = GridPoint(x: (to.x - from.x).signum(), y: (to.y - from.y).signum())
            let door = building.cells(from: from, to: to).dropFirst().contains { isDoor($0) }
            if case .walk(var last)? = legs.last, last.heading == heading {
                last.steps += length
                last.end = to
                last.throughDoor = last.throughDoor || door
                legs[legs.count - 1] = .walk(last)
            } else {
                legs.append(.walk(Run(heading: heading, steps: length, end: to, throughDoor: door)))
            }
        }

        let destinationName = building.location(route.destinationID)?.name ?? route.destinationID
        var result: [RouteInstruction] = []
        for (index, leg) in legs.enumerated() {
            let next: Leg? = index + 1 < legs.count ? legs[index + 1] : nil
            switch leg {
            case .ride(let kind, let from, let to):
                // A ride right after a walk is already said in that walk's instruction.
                if index > 0, case .walk = legs[index - 1] { continue }
                let arrival = next == nil ? " You will arrive at \(destinationName)." : ""
                result.append(RouteInstruction(
                    steps: 0,
                    turn: .floorChange,
                    decisionPoint: from,
                    text: rideText(kind, from: from, to: to) + arrival
                ))
            case .walk(let run):
                let walk = "Walk \(stepsText(run.steps))\(run.throughDoor ? " through the door" : "")"
                switch next {
                case .walk(let nextRun)?:
                    let cross = run.heading.x * nextRun.heading.y - run.heading.y * nextRun.heading.x
                    let dot = run.heading.x * nextRun.heading.x + run.heading.y * nextRun.heading.y
                    let turn: Turn = cross < 0 ? .left : .right
                    let action = (cross == 0 && dot < 0) ? "turn around" : "turn \(turn.rawValue)"
                    result.append(RouteInstruction(
                        steps: run.steps,
                        turn: turn,
                        decisionPoint: run.end,
                        text: "\(walk). Then \(action)."
                    ))
                case .ride(let kind, let from, let to)?:
                    let place = kind == .elevator ? "the elevator" : "the stairs"
                    // The ride itself may be the last leg (for example, to the elevators on the other floor).
                    let arrival = index + 2 >= legs.count ? " You will arrive at \(destinationName)." : ""
                    result.append(RouteInstruction(
                        steps: run.steps,
                        turn: .floorChange,
                        decisionPoint: run.end,
                        text: "\(walk) to \(place). Then \(lowercasedFirst(rideText(kind, from: from, to: to)))\(arrival)"
                    ))
                case nil:
                    result.append(RouteInstruction(
                        steps: run.steps,
                        turn: .arrive,
                        decisionPoint: run.end,
                        text: "\(walk). You will arrive at \(destinationName)."
                    ))
                }
            }
        }
        return result
    }

    /// "Take the elevator down to Floor 1."
    func rideText(_ kind: Connection.Kind, from: GridPoint, to: GridPoint) -> String {
        let fromFloor = building.floor(at: from)
        let toFloor = building.floor(at: to)
        let direction: String
        if let fromFloor, let toFloor {
            direction = toFloor.level < fromFloor.level ? " down" : " up"
        } else {
            direction = ""
        }
        let target = toFloor.map { " to \($0.name)" } ?? ""
        let what = kind == .elevator ? "the elevator" : "the stairs"
        return "Take \(what)\(direction)\(target)."
    }

    private func lowercasedFirst(_ text: String) -> String {
        guard let first = text.first else { return text }
        return first.lowercased() + text.dropFirst()
    }

    private func stepsText(_ count: Int) -> String {
        units.phrase(steps: count)
    }
}
