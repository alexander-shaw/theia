import XCTest
@testable import TheiaDemo

/// End-to-end checks on the two-floor demo building: room-to-room routes on and between floors,
/// recalculating after a wrong turn or a wrong room, and the positioning pipeline that runs in the background.
@MainActor
final class FloorsAndReroutingTests: XCTestCase {
    private func building() throws -> Building {
        try BuildingLoader.load(bundle: Bundle(for: EventLog.self))
    }

    private func liveModel(_ profile: RadioProfile = .noiseless, speaker: RecordingSpeaker = RecordingSpeaker()) throws -> DemoModel {
        DemoModel(building: try building(), speaker: speaker, radioProfile: profile)
    }

    private func instructions(from start: String, to destination: String) throws -> [String] {
        let b = try building()
        guard case .route(let route) = RoutePlanner(building: b).plan(from: try XCTUnwrap(b.location(start)).point, to: destination) else {
            XCTFail("no route from \(start) to \(destination)")
            return []
        }
        return InstructionGenerator(building: b).instructions(for: route).map(\.text)
    }

    /// Walks Theia's current route, then keeps scanning in place so a noisy radio can confirm arrival.
    private func followRoute(_ model: DemoModel, limit: Int = 200) {
        var cells = model.navRouteCells
        // After a recalculation the person may already stand on the new route: continue from there.
        if let here = cells.firstIndex(of: model.simulator.position) { cells = Array(cells.dropFirst(here + 1)) }
        model.simulator.setAutoPath(cells)
        for _ in 0..<limit {
            if case .arrived = model.navState { return }
            if !model.simulator.stepAlongPath() { break }
        }
        for _ in 0..<20 {
            if case .arrived = model.navState { return }
            model.scanNow()
        }
    }

    // MARK: Building and routes

    func testTwoFloorsAreValidAndLinkedByElevatorAndStairs() throws {
        let b = try building()
        XCTAssertEqual(b.validate(), [])
        XCTAssertEqual(b.floors?.map(\.name), ["Floor 3", "Floor 1"])
        XCTAssertGreaterThanOrEqual(b.destinations.count, 20)
        XCTAssertEqual(b.connections.filter { $0.kind == .elevator }.count, 1)
        XCTAssertEqual(b.connections.filter { $0.kind == .stairs }.count, 1)
        XCTAssertEqual(b.floor(at: try XCTUnwrap(b.location("room102")).point)?.name, "Floor 1")
        XCTAssertEqual(b.floor(at: try XCTUnwrap(b.location("room302")).point)?.name, "Floor 3")
    }

    func testRoom302ToRoom102TakesTheElevatorDown() throws {
        XCTAssertEqual(try instructions(from: "room302", to: "room102"), [
            "Walk 5 steps through the door. Then turn right.",
            "Walk 9 steps to the elevator. Then take the elevator down to Floor 1.",
            "Walk 6 steps. Then turn right.",
            "Walk 10 steps. Then turn left.",
            "Walk 4 steps through the door. You will arrive at Room 102.",
        ])
    }

    func testRoom102ToRoom302TakesTheElevatorUp() throws {
        XCTAssertEqual(try instructions(from: "room102", to: "room302"), [
            "Walk 4 steps through the door. Then turn right.",
            "Walk 10 steps. Then turn left.",
            "Walk 6 steps to the elevator. Then take the elevator up to Floor 3.",
            "Walk 9 steps. Then turn left.",
            "Walk 5 steps through the door. You will arrive at Room 302.",
        ])
    }

    func testTheStairsAreUsedWhenTheyAreCloser() throws {
        XCTAssertEqual(try instructions(from: "room310", to: "cafeteria"), [
            "Walk 5 steps through the door. Then turn right.",
            "Walk 3 steps to the stairs. Then take the stairs down to Floor 1.",
            "Walk 6 steps. Then turn right.",
            "Walk 7 steps. Then turn right.",
            "Walk 6 steps through the door. You will arrive at Cafeteria.",
        ])
    }

    func testEveryRoomReachesEveryOtherRoomWithUnbrokenSteps() throws {
        let b = try building()
        let planner = RoutePlanner(building: b)
        let generator = InstructionGenerator(building: b)
        for from in b.destinations {
            for to in b.destinations where to.id != from.id {
                guard case .route(let route) = planner.plan(from: from.point, to: to.id) else {
                    XCTFail("no route from \(from.name) to \(to.name)")
                    continue
                }
                XCTAssertEqual(route.cells.last, to.point, "\(from.name) to \(to.name)")
                var previous = from.point
                for cell in route.cells {
                    let step = previous.manhattan(to: cell)
                    if step != 1 {
                        // Only an elevator or stairs ride may jump, and only between floors.
                        let ride = b.transitionTarget(from: previous)
                        XCTAssertEqual(ride?.to, cell, "\(from.name) to \(to.name): jump at \(previous)")
                    }
                    XCTAssertTrue(b.isWalkable(cell), "\(from.name) to \(to.name): \(cell) not walkable")
                    previous = cell
                }
                let texts = generator.instructions(for: route).map(\.text)
                XCTAssertFalse(texts.isEmpty)
                XCTAssertEqual(texts.last?.hasSuffix("You will arrive at \(to.name)."), true, "\(from.name) to \(to.name): \(texts)")
            }
        }
    }

    func testRoutesStartFromAnywhereInsideARoom() throws {
        let b = try building()
        // A corner of Room 301, away from its door and its center.
        guard case .route(let route) = RoutePlanner(building: b).plan(from: GridPoint(x: 2, y: 3), to: "room102") else {
            return XCTFail("expected a route from inside Room 301")
        }
        XCTAssertEqual(route.cells.last, try XCTUnwrap(b.location("room102")).point)
        XCTAssertFalse(InstructionGenerator(building: b).instructions(for: route).isEmpty)
    }

    // MARK: Live app (radio scans, positioning pipeline, turn-by-turn)

    func testLiveRoom302ToRoom102() throws {
        let speaker = RecordingSpeaker()
        let model = try liveModel(speaker: speaker)
        model.simulator.reset(to: "room302")
        model.startNavigation(to: "room102")
        XCTAssertEqual(model.lastSpoken, "Walk 5 steps through the door. Then turn right.")
        followRoute(model)
        XCTAssertEqual(model.navState, .arrived(destinationID: "room102"), "spoken: \(speaker.spoken)")
        XCTAssertTrue(speaker.spoken.contains("Take the elevator down to Floor 1."), "spoken: \(speaker.spoken)")
        XCTAssertTrue(speaker.spoken.contains { $0.hasPrefix("You are on Floor 1.") }, "spoken: \(speaker.spoken)")
        XCTAssertEqual(model.building.floor(at: model.simulator.position)?.name, "Floor 1")
    }

    func testLiveRoom302ToRoom102WithNoisySignals() throws {
        let speaker = RecordingSpeaker()
        let model = try liveModel(.standard, speaker: speaker)
        model.simulator.reset(to: "room302")
        // With a noisy radio a new place must hold for a few scans before Theia trusts it.
        for _ in 0..<10 { model.scanNow() }
        XCTAssertEqual(model.theiaEstimate?.description, "Room 302")
        model.startNavigation(to: "room102")
        followRoute(model)
        XCTAssertEqual(model.navState, .arrived(destinationID: "room102"), "spoken: \(speaker.spoken)")
    }

    func testSimpleModeRoom302ToRoom102() throws {
        let model = DemoModel(building: try building())
        model.simulator.reset(to: "room302")
        model.startNavigation(to: "room102")
        followRoute(model)
        XCTAssertEqual(model.navState, .arrived(destinationID: "room102"))
    }

    func testWrongTurnRecalculatesAndStillArrives() throws {
        let speaker = RecordingSpeaker()
        let model = try liveModel(speaker: speaker)
        model.simulator.reset(to: "restroom")
        model.startNavigation(to: "room303")
        // Out of the restroom through its door to the corridor, where the route turns left (west).
        for _ in 0..<5 { model.simulator.move(.north) }
        XCTAssertTrue(speaker.spoken.contains { $0.hasPrefix("Turn left now.") }, "spoken: \(speaker.spoken)")
        // Wrong turn: east instead of west, until Theia notices.
        for _ in 0..<8 where !speaker.spoken.contains("Off route. Recalculating.") { model.simulator.move(.east) }
        XCTAssertTrue(speaker.spoken.contains("Off route. Recalculating."), "spoken: \(speaker.spoken)")
        XCTAssertEqual(model.navState, .navigating(destinationID: "room303"))
        followRoute(model)
        XCTAssertEqual(model.navState, .arrived(destinationID: "room303"), "spoken: \(speaker.spoken)")
    }

    /// Scenario 4 (Laura): a wrong turn on the way from Room 302 to Room 102 on the other floor.
    func testScenario4WrongTurnFromRoom302RecalculatesAndReachesRoom102() throws {
        let speaker = RecordingSpeaker()
        let model = try liveModel(speaker: speaker)
        model.simulator.reset(to: "room302")
        model.startNavigation(to: "room102")
        XCTAssertEqual(model.lastSpoken, "Walk 5 steps through the door. Then turn right.")
        // Out of Room 302 through its door to the corridor, where the route turns right (west, to the elevator).
        for _ in 0..<5 { model.simulator.move(.south) }
        // Wrong turn: east instead of west, until Theia notices.
        for _ in 0..<8 where !speaker.spoken.contains("Off route. Recalculating.") { model.simulator.move(.east) }
        XCTAssertTrue(speaker.spoken.contains("Off route. Recalculating."), "spoken: \(speaker.spoken)")
        XCTAssertEqual(model.navState, .navigating(destinationID: "room102"))
        followRoute(model)
        XCTAssertEqual(model.navState, .arrived(destinationID: "room102"), "spoken: \(speaker.spoken)")
        XCTAssertEqual(model.building.floor(at: model.simulator.position)?.name, "Floor 1")
    }

    func testWalkingIntoTheWrongRoomRecalculatesFromInsideIt() throws {
        let speaker = RecordingSpeaker()
        let model = try liveModel(speaker: speaker)
        model.startNavigation(to: "room303")
        // North up the south hallway to the Coffee Shop door, then into the shop instead of continuing.
        for _ in 0..<7 { model.simulator.move(.north) }
        XCTAssertEqual(model.simulator.position, GridPoint(x: 15, y: 17))
        for _ in 0..<5 where !speaker.spoken.contains("Off route. Recalculating.") { model.simulator.move(.east) }
        XCTAssertTrue(speaker.spoken.contains("Off route. Recalculating."), "spoken: \(speaker.spoken)")
        XCTAssertEqual(model.navState, .navigating(destinationID: "room303"), "spoken: \(speaker.spoken)")
        XCTAssertGreaterThan(model.simulator.position.x, 16, "the person is inside the Coffee Shop")
        followRoute(model)
        XCTAssertEqual(model.navState, .arrived(destinationID: "room303"), "spoken: \(speaker.spoken)")
    }

    func testRidingTheElevatorByHandFollowsThePerson() throws {
        let model = try liveModel()
        model.simulator.reset(to: "elevators")
        XCTAssertTrue(model.simulator.ride())
        XCTAssertEqual(model.building.floor(at: model.simulator.position)?.name, "Floor 1")
        // Theia's own estimate follows from the radio scans alone.
        let estimate = try XCTUnwrap(model.theiaEstimate)
        XCTAssertEqual(model.building.floor(at: estimate.point)?.name, "Floor 1")
        XCTAssertTrue(model.simulator.ride())
        XCTAssertEqual(model.building.floor(at: model.simulator.position)?.name, "Floor 3")
    }

    // MARK: Background processing

    func testScanningRunsContinuouslyWithoutInput() throws {
        let model = try liveModel(.standard)
        let before = model.monitor.scanCount
        model.startScanning(interval: 0.05)
        let waited = expectation(description: "scans keep arriving")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { waited.fulfill() }
        wait(for: [waited], timeout: 3)
        model.stopScanning()
        // About 20 scans in a second; allow a slow test machine.
        XCTAssertGreaterThan(model.monitor.scanCount - before, 5)
        XCTAssertNotNil(model.monitor.fix)
        XCTAssertGreaterThan(model.monitor.processingMillis, 0)
    }

    func testNoisyScansAreFilteredIntoAnAccurateFix() throws {
        let model = try liveModel(.standard)
        model.simulator.reset(to: "room102")
        for _ in 0..<30 { model.scanNow() }
        let fix = try XCTUnwrap(model.monitor.fix)
        // Raw signal strengths jump around by several dB; Theia still settles on the right floor and room.
        XCTAssertNotNil(model.monitor.errorMeters)
        XCTAssertFalse(fix.beacons.isEmpty)
        XCTAssertTrue(fix.nearIDs.contains { id in model.building.beacons.first { $0.id == id }?.locationID == "room102" })
        XCTAssertEqual(model.building.floor(at: fix.cell)?.name, "Floor 1")
        // The radio map knows the room's walls, so the fix lands within a step or two of the person.
        XCTAssertLessThanOrEqual(fix.cell.manhattan(to: model.simulator.position), 2)
        XCTAssertEqual(model.theiaEstimate?.description, "Room 102")
    }
}
