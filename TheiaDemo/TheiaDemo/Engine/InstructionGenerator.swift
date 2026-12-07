import Foundation

enum Turn: String, Equatable {
    case left, right, straight, arrive
}

struct RouteInstruction: Equatable {
    let steps: Int
    let turn: Turn
    let decisionPoint: GridPoint
    let text: String
}

/// Turns a route into spoken-style instructions: straight runs ending in a turn, then the arrival.
struct InstructionGenerator {
    let building: Building

    private struct Run {
        var heading: GridPoint
        var steps: Int
        var end: GridPoint
        var throughDoor: Bool
    }

    private func isDoor(_ cell: GridPoint) -> Bool {
        building.areas.contains { $0.kind == .door && $0.rect.contains(cell) }
    }

    func instructions(for route: Route) -> [RouteInstruction] {
        var runs: [Run] = []
        for index in 1..<max(1, route.points.count) {
            let from = route.points[index - 1]
            let to = route.points[index]
            let length = from.manhattan(to: to)
            guard length > 0 else { continue }
            let heading = GridPoint(x: (to.x - from.x).signum(), y: (to.y - from.y).signum())
            let door = building.cells(from: from, to: to).dropFirst().contains { isDoor($0) }
            if let last = runs.last, last.heading == heading {
                runs[runs.count - 1].steps += length
                runs[runs.count - 1].end = to
                runs[runs.count - 1].throughDoor = last.throughDoor || door
            } else {
                runs.append(Run(heading: heading, steps: length, end: to, throughDoor: door))
            }
        }

        let destinationName = building.location(route.destinationID)?.name ?? route.destinationID
        var result: [RouteInstruction] = []
        for (index, run) in runs.enumerated() {
            let walk = "Walk \(stepsText(run.steps))\(run.throughDoor ? " through the door" : "")."
            if index + 1 < runs.count {
                let next = runs[index + 1].heading
                let cross = run.heading.x * next.y - run.heading.y * next.x
                let dot = run.heading.x * next.x + run.heading.y * next.y
                let turn: Turn = cross < 0 ? .left : .right
                let action = (cross == 0 && dot < 0) ? "turn around" : "turn \(turn.rawValue)"
                result.append(RouteInstruction(
                    steps: run.steps,
                    turn: turn,
                    decisionPoint: run.end,
                    text: "\(walk) Then \(action)."
                ))
            } else {
                result.append(RouteInstruction(
                    steps: run.steps,
                    turn: .arrive,
                    decisionPoint: run.end,
                    text: "\(walk) You will arrive at \(destinationName)."
                ))
            }
        }
        return result
    }

    private func stepsText(_ count: Int) -> String {
        count == 1 ? "1 step" : "\(count) steps"
    }
}
