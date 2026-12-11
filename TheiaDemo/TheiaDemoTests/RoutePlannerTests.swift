import XCTest
@testable import TheiaDemo

final class RoutePlannerTests: XCTestCase {
    private func bundled() throws -> Building {
        try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self))
    }

    private func route(_ result: RouteResult, file: StaticString = #filePath, line: UInt = #line) -> Route? {
        guard case .route(let r) = result else {
            XCTFail("expected a route, got \(result)", file: file, line: line)
            return nil
        }
        return r
    }

    func testEntranceToRoom303() throws {
        let building = try bundled()
        let start = GridPoint(x: 7, y: 26)
        let result = RoutePlanner(building: building).plan(from: start, to: "room303")
        guard let r = route(result) else { return }
        XCTAssertEqual(r.totalSteps, 18)
        XCTAssertEqual(r.nodeIDs.last, "room303")
        XCTAssertEqual(r.cells.count, 18)
        XCTAssertEqual(r.cells.last, GridPoint(x: 1, y: 14))
        var previous = start
        for cell in r.cells {
            XCTAssertEqual(previous.manhattan(to: cell), 1)
            XCTAssertTrue(building.isWalkable(cell))
            previous = cell
        }
        let instructions = InstructionGenerator(building: building).instructions(for: r)
        XCTAssertEqual(instructions.map(\.text), [
            "Walk 12 steps. Then turn left.",
            "Walk 6 steps. You will arrive at Room 303."
        ])
        XCTAssertEqual(instructions.map(\.turn), [.left, .arrive])
        XCTAssertEqual(instructions.first?.decisionPoint, GridPoint(x: 7, y: 14))
    }

    func testEntranceToRoom310GoesAroundPillar() throws {
        let building = try bundled()
        let result = RoutePlanner(building: building).plan(from: GridPoint(x: 7, y: 26), to: "room310")
        guard let r = route(result) else { return }
        XCTAssertEqual(r.totalSteps, 22)
        XCTAssertFalse(r.cells.contains(GridPoint(x: 10, y: 14)))
        let instructions = InstructionGenerator(building: building).instructions(for: r)
        XCTAssertEqual(instructions.count, 6)
        XCTAssertEqual(instructions.first?.text, "Walk 12 steps. Then turn right.")
        XCTAssertEqual(instructions.last?.turn, .arrive)
    }

    func testStartOnHallwaySegment() throws {
        let building = try bundled()
        let planner = RoutePlanner(building: building)
        let generator = InstructionGenerator(building: building)

        guard let toRoom302 = route(planner.plan(from: GridPoint(x: 7, y: 18), to: "room302")) else { return }
        XCTAssertEqual(toRoom302.totalSteps, 10)
        XCTAssertEqual(generator.instructions(for: toRoom302).map(\.text), ["Walk 10 steps. You will arrive at Room 302."])

        guard let toRoom303 = route(planner.plan(from: GridPoint(x: 4, y: 14), to: "room303")) else { return }
        XCTAssertEqual(toRoom303.totalSteps, 3)
        let instructions = generator.instructions(for: toRoom303)
        XCTAssertEqual(instructions.count, 1)
        XCTAssertEqual(instructions.first?.turn, .arrive)
    }

    func testAlreadyThereAndUnknownDestination() throws {
        let planner = RoutePlanner(building: try bundled())
        XCTAssertEqual(planner.plan(from: GridPoint(x: 7, y: 26), to: "entrance"), .alreadyThere)
        XCTAssertEqual(planner.plan(from: GridPoint(x: 7, y: 26), to: "nowhere"), .unknownDestination("nowhere"))
    }

    func testStartOffTheGraphWalksToTheNearestHallwayFirst() throws {
        let planner = RoutePlanner(building: try bundled())
        // (8, 26) is inside the lobby but not on a hallway segment.
        guard case .route(let r) = planner.plan(from: GridPoint(x: 8, y: 26), to: "room302") else {
            return XCTFail("expected a route from inside the lobby")
        }
        XCTAssertEqual(r.points.first, GridPoint(x: 8, y: 26))
        XCTAssertEqual(r.cells.last, try bundled().location("room302")?.point)
        // Every step moves one cell.
        var previous = GridPoint(x: 8, y: 26)
        for cell in r.cells {
            XCTAssertEqual(previous.manhattan(to: cell), 1)
            previous = cell
        }
    }

    func testStartInsideAWallHasNoRoute() throws {
        let planner = RoutePlanner(building: try bundled())
        XCTAssertEqual(
            planner.plan(from: GridPoint(x: 0, y: 0), to: "room302"),
            .noRoute("Current location is not on a known path")
        )
    }

    private func tinyBuilding(connections: [Connection]) -> Building {
        func location(_ id: String, _ name: String, _ x: Int) -> Location {
            Location(id: id, name: name, kind: .room, point: GridPoint(x: x, y: 0), isDestination: true, aliases: [])
        }
        return Building(
            name: "Tiny",
            width: 5,
            height: 1,
            areas: [Area(id: "hall", kind: .hallway, rect: GridRect(x: 0, y: 0, width: 5, height: 1))],
            locations: [location("a", "Alpha", 0), location("b", "Bravo", 1), location("c", "Charlie", 4)],
            connections: connections,
            beacons: [],
            obstacles: []
        )
    }

    func testUnreachableDestinationHasNoRoute() {
        let building = tinyBuilding(connections: [Connection(from: "a", to: "b")])
        let result = RoutePlanner(building: building).plan(from: GridPoint(x: 0, y: 0), to: "c")
        guard case .noRoute(let message) = result else { return XCTFail("expected noRoute, got \(result)") }
        XCTAssertTrue(message.contains("No route"))
        XCTAssertTrue(message.contains("Charlie"))
    }

    func testSingleStepUsesSingularWording() {
        let building = tinyBuilding(connections: [Connection(from: "a", to: "b")])
        guard let r = route(RoutePlanner(building: building).plan(from: GridPoint(x: 0, y: 0), to: "b")) else { return }
        XCTAssertEqual(r.totalSteps, 1)
        XCTAssertEqual(
            InstructionGenerator(building: building).instructions(for: r).map(\.text),
            ["Walk 1 step. You will arrive at Bravo."]
        )
    }
}
