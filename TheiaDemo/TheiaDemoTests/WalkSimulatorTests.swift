import XCTest
@testable import TheiaDemo

@MainActor
final class WalkSimulatorTests: XCTestCase {
    private func makeSimulator(start: String = "entrance") throws -> WalkSimulator {
        let building = try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self))
        return WalkSimulator(building: building, log: EventLog(), start: start)
    }

    func testStartsAtEntrance() throws {
        let sim = try makeSimulator()
        XCTAssertEqual(sim.position, GridPoint(x: 7, y: 26))
        XCTAssertEqual(sim.stepCount, 0)
    }

    func testMoveNorthUpdatesPositionAndSteps() throws {
        let sim = try makeSimulator()
        XCTAssertTrue(sim.move(.north))
        XCTAssertEqual(sim.position, GridPoint(x: 7, y: 25))
        XCTAssertEqual(sim.stepCount, 1)
        XCTAssertEqual(sim.heading, .north)
    }

    func testWalkingIntoWallIsBlocked() throws {
        let sim = try makeSimulator()
        XCTAssertTrue(sim.move(.east))
        XCTAssertEqual(sim.position, GridPoint(x: 8, y: 26))
        XCTAssertFalse(sim.move(.east))
        XCTAssertEqual(sim.position, GridPoint(x: 8, y: 26))
        XCTAssertEqual(sim.stepCount, 1)
        XCTAssertEqual(sim.log.entries.last?.message, "Blocked: wall or obstacle to the east")
    }

    func testOnStepFiresPerSuccessfulMove() throws {
        let sim = try makeSimulator()
        var seen: [GridPoint] = []
        sim.onStep = { seen.append($0) }
        sim.move(.north)
        sim.move(.north)
        sim.move(.east) // blocked: (8,24) is not walkable
        XCTAssertEqual(seen, [GridPoint(x: 7, y: 25), GridPoint(x: 7, y: 24)])
    }

    func testResetMovesToLocationAndClearsState() throws {
        let sim = try makeSimulator()
        sim.move(.north)
        sim.setAutoPath([GridPoint(x: 7, y: 24)])
        sim.reset(to: "cross")
        XCTAssertEqual(sim.position, GridPoint(x: 7, y: 14))
        XCTAssertEqual(sim.stepCount, 0)
        XCTAssertTrue(sim.autoPath.isEmpty)
        XCTAssertFalse(sim.isAutoWalking)
    }

    func testDemoPathToRoom303() throws {
        let sim = try makeSimulator()
        let path = sim.demoPath(to: "room303")
        XCTAssertEqual(path.last, GridPoint(x: 1, y: 14))
        XCTAssertEqual(path.count, 18)
        var previous = sim.position
        for cell in path {
            XCTAssertEqual(previous.manhattan(to: cell), 1)
            XCTAssertTrue(sim.building.isWalkable(cell))
            previous = cell
        }
    }

    func testStepAlongPathWalksOneCellAtATime() throws {
        let sim = try makeSimulator()
        sim.setAutoPath(sim.demoPath(to: "restroom"))
        XCTAssertEqual(sim.autoPath.count, 2)
        XCTAssertTrue(sim.stepAlongPath())
        XCTAssertEqual(sim.position, GridPoint(x: 7, y: 25))
        XCTAssertEqual(sim.autoPath.count, 1)
        XCTAssertTrue(sim.stepAlongPath())
        XCTAssertEqual(sim.position, GridPoint(x: 7, y: 24))
        XCTAssertFalse(sim.stepAlongPath())
    }

    func testSetAutoPathDropsLeadingCurrentPosition() throws {
        let sim = try makeSimulator()
        sim.setAutoPath([GridPoint(x: 7, y: 26), GridPoint(x: 7, y: 25)])
        XCTAssertEqual(sim.autoPath, [GridPoint(x: 7, y: 25)])
    }

    func testPillarBlocksWalkingEastFromWestOfPillar() throws {
        let sim = try makeSimulator(start: "pillar_w")
        XCTAssertEqual(sim.position, GridPoint(x: 9, y: 14))
        XCTAssertFalse(sim.move(.east))
        XCTAssertEqual(sim.position, GridPoint(x: 9, y: 14))
    }
}
