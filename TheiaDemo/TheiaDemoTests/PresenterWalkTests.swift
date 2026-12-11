import XCTest
@testable import TheiaDemo

/// Walks the demo the way a presenter does: the live radio (noisy signals, several scans per step) and only
/// the arrow and E keys, following the presenter key hint. These caught Theia saying "Off route" on correct
/// steps and giving up on Floor 1 when positions came from trilateration alone.
@MainActor
final class PresenterWalkTests: XCTestCase {
    private struct Walk {
        var arrived = false
        var steps = 0
        var offRoute = 0
        var maxErrorCells = 0
        var spoken: [String] = []
    }

    private func liveModel(noise: Double = RadioProfile.standard.noiseSigma) throws -> (DemoModel, RecordingSpeaker) {
        let speaker = RecordingSpeaker()
        let model = DemoModel(
            building: try BuildingLoader.load(bundle: Bundle(for: EventLog.self)),
            speaker: speaker,
            radioProfile: .standard
        )
        model.setRadioNoise(noise)
        return (model, speaker)
    }

    private func startNavigation(_ model: DemoModel, from start: String, to destination: String) {
        model.simulator.reset(to: start)
        for _ in 0..<15 { model.scanNow() }
        model.startNavigation(to: destination)
    }

    /// Presses the key the presenter hint shows, with `scansPerStep` scans (0.2 s each) between presses.
    private func walkByHints(
        _ model: DemoModel,
        _ speaker: RecordingSpeaker,
        scansPerStep: Int = 2,
        pauseEvery: Int = 0,
        limit: Int = 120
    ) -> Walk {
        var walk = Walk()
        let before = speaker.spoken.count
        while walk.steps < limit {
            if case .arrived = model.navState { walk.arrived = true; break }
            switch model.keyHint {
            case .walk(let direction): model.handleKey(.walk(direction))
            case .ride: model.handleKey(.ride)
            case .none: break
            }
            walk.steps += 1
            let pause = pauseEvery > 0 && walk.steps % pauseEvery == 0 ? 25 : 0
            for _ in 0..<(scansPerStep + pause) { model.scanNow() }
            if let fix = model.positioner.lastFix {
                walk.maxErrorCells = max(walk.maxErrorCells, fix.cell.manhattan(to: model.simulator.position))
            }
        }
        if case .arrived = model.navState { walk.arrived = true }
        walk.spoken = Array(speaker.spoken[before...])
        walk.offRoute = walk.spoken.filter { $0.contains("Off route") }.count
        return walk
    }

    private func assertCleanWalk(from start: String, to destination: String, noise: Double = 2, pauseEvery: Int = 0,
                                 file: StaticString = #filePath, line: UInt = #line) throws {
        let (model, speaker) = try liveModel(noise: noise)
        startNavigation(model, from: start, to: destination)
        XCTAssertTrue(model.navState.isNavigating, "\(start) -> \(destination) did not start", file: file, line: line)
        let walk = walkByHints(model, speaker, pauseEvery: pauseEvery)
        XCTAssertTrue(walk.arrived, "\(start) -> \(destination) did not arrive: \(walk.spoken)", file: file, line: line)
        XCTAssertEqual(walk.offRoute, 0, "\(start) -> \(destination) said off route on correct steps: \(walk.spoken)",
                       file: file, line: line)
        XCTAssertLessThanOrEqual(walk.maxErrorCells, noise > 3 ? 8 : 3, "\(start) -> \(destination)", file: file, line: line)
    }

    // MARK: Demo routes

    func testRoom302ToRoom102ByKeysSaysEachTurnOnce() throws {
        let (model, speaker) = try liveModel()
        startNavigation(model, from: "room302", to: "room102")
        let walk = walkByHints(model, speaker)
        XCTAssertTrue(walk.arrived)
        XCTAssertEqual(walk.offRoute, 0)
        XCTAssertLessThanOrEqual(walk.maxErrorCells, 2)
        XCTAssertLessThanOrEqual(walk.steps, 36)
        XCTAssertEqual(walk.spoken.filter { $0.hasPrefix("Turn ") }.count, 3, "\(walk.spoken)")
        XCTAssertTrue(walk.spoken.contains { $0.hasPrefix("You are on Floor 1.") }, "\(walk.spoken)")
        XCTAssertEqual(walk.spoken.last, "You have arrived at Room 102.")
    }

    func testDemoRoutesArriveWithoutFalseOffRoute() throws {
        for (start, destination) in [
            ("entrance", "room302"), ("entrance", "lab305"), ("room301", "coffee"),
            ("room102", "room302"), ("room310", "cafeteria"), ("front_entrance", "library306"),
            ("auditorium", "room104"), ("room106", "lab305"),
        ] {
            try assertCleanWalk(from: start, to: destination)
        }
    }

    func testStandingStillOftenStaysOnRoute() throws {
        try assertCleanWalk(from: "room302", to: "room102", pauseEvery: 4)
    }

    func testNoisierRadioStillArrives() throws {
        try assertCleanWalk(from: "room302", to: "room102", noise: 5, pauseEvery: 7)
    }

    // MARK: Standing still

    func testStandingInTheNarrowHallwayDoesNotRecalculate() throws {
        let (model, speaker) = try liveModel()
        startNavigation(model, from: "room302", to: "lab305")
        // Walk out to the 1-cell hallway, then wait there for ten seconds.
        for _ in 0..<5 { model.handleKey(.walk(.south)); model.scanNow() }
        XCTAssertEqual(model.simulator.position, GridPoint(x: 10, y: 12))
        let before = speaker.spoken.count
        for _ in 0..<50 { model.scanNow() }
        XCTAssertFalse(speaker.spoken[before...].contains { $0.contains("Off route") }, "\(speaker.spoken[before...])")
        XCTAssertTrue(model.navState.isNavigating)
    }

    func testFloor1FixIsAccurateRightAfterTheElevator() throws {
        let (model, speaker) = try liveModel()
        model.simulator.reset(to: "elevators")
        for _ in 0..<10 { model.scanNow() }
        model.startNavigation(to: "room102")
        let before = speaker.spoken.count
        model.handleKey(.ride)
        for _ in 0..<40 {
            model.scanNow()
            let fix = try XCTUnwrap(model.positioner.lastFix)
            XCTAssertLessThanOrEqual(fix.cell.manhattan(to: model.simulator.position), 2)
            XCTAssertEqual(model.building.floor(at: fix.cell)?.name, "Floor 1")
        }
        let said = Array(speaker.spoken[before...])
        XCTAssertFalse(said.contains { $0.contains("Off route") }, "\(said)")
        XCTAssertEqual(said.filter { $0.hasPrefix("You are on Floor 1.") }.count, 1, "\(said)")
    }

    // MARK: Wrong turns and hints

    func testWrongWayRecalculatesThenTheHintsLeadBack() throws {
        let (model, speaker) = try liveModel()
        startNavigation(model, from: "room302", to: "room102")
        for _ in 0..<5 { model.handleKey(.walk(.south)); model.scanNow(); model.scanNow() }
        // Theia says turn right (west); walk east instead.
        XCTAssertEqual(model.keyHint, .walk(.west))
        for _ in 0..<5 { model.handleKey(.walk(.east)); for _ in 0..<3 { model.scanNow() } }
        XCTAssertTrue(speaker.spoken.contains("Off route. Recalculating."), "\(speaker.spoken)")
        XCTAssertEqual(model.keyHint, .walk(.west))
        let walk = walkByHints(model, speaker)
        XCTAssertTrue(walk.arrived, "\(walk.spoken)")
    }

    func testKeyHintNamesTheArrowAndTheElevator() throws {
        let (model, _) = try liveModel()
        XCTAssertEqual(model.keyHint, .none)
        startNavigation(model, from: "room302", to: "room102")
        XCTAssertEqual(model.keyHint, .walk(.south))
        XCTAssertEqual(model.keyHint.text, "Press \u{2193} (Down arrow)")
        model.simulator.reset(to: "elevators")
        for _ in 0..<10 { model.scanNow() }
        XCTAssertEqual(model.keyHint, .ride(.elevator))
        model.stopNavigation()
        XCTAssertEqual(model.keyHint, .none)
    }
}
