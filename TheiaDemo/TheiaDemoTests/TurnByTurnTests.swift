import XCTest
@testable import TheiaDemo

/// Live turn-by-turn guidance from fine positions (the radio pipeline), as in the live app.
@MainActor
final class TurnByTurnTests: XCTestCase {
    private func makeModel() throws -> (DemoModel, RecordingSpeaker) {
        let speaker = RecordingSpeaker()
        let model = DemoModel(
            building: try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self)),
            speaker: speaker,
            radioProfile: .noiseless
        )
        return (model, speaker)
    }

    private func walk(_ model: DemoModel, _ direction: WalkSimulator.Direction, _ steps: Int) {
        for _ in 0..<steps { model.simulator.move(direction) }
    }

    func testCountdownToTheTurn() throws {
        let (model, _) = try makeModel()
        model.startNavigation(to: "room303")
        XCTAssertEqual(model.lastSpoken, "Walk 12 steps. Then turn left.")
        walk(model, .north, 5)
        let progress = try XCTUnwrap(model.navProgress)
        XCTAssertEqual(progress.turn, .left)
        XCTAssertGreaterThanOrEqual(progress.stepsToTurn, 5)
        XCTAssertLessThanOrEqual(progress.stepsToTurn, 9)
        XCTAssertGreaterThan(progress.fraction, 0)
        XCTAssertLessThan(model.navRouteCells.count, 18)
    }

    func testWarnsBeforeTheTurnThenGivesTheNextDirection() throws {
        let (model, speaker) = try makeModel()
        model.startNavigation(to: "room303")
        walk(model, .north, 12)
        XCTAssertTrue(
            speaker.spoken.contains { $0.hasPrefix("In ") && $0.hasSuffix("turn left.") },
            "spoken: \(speaker.spoken)"
        )
        walk(model, .west, 1)
        XCTAssertTrue(
            speaker.spoken.contains { $0.hasPrefix("Turn left now.") },
            "spoken: \(speaker.spoken)"
        )
        XCTAssertEqual(model.navState, .navigating(destinationID: "room303"))
        walk(model, .west, 5)
        XCTAssertEqual(model.navState, .arrived(destinationID: "room303"))
    }

    func testLeavingTheRouteRecalculates() throws {
        let (model, speaker) = try makeModel()
        model.startNavigation(to: "room303")
        walk(model, .north, 12)
        // Keep going north past the turn.
        walk(model, .north, 7)
        XCTAssertTrue(model.log.entries.contains { $0.message.contains("Off route") }, "log: \(model.log.entries.map(\.message))")
        XCTAssertTrue(speaker.spoken.contains("Off route. Recalculating."))
        XCTAssertEqual(model.navState, .navigating(destinationID: "room303"))
        XCTAssertFalse(model.navRouteCells.isEmpty)
    }

    func testSimpleModeHasNoFineProgress() throws {
        let model = DemoModel(building: try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self)))
        model.startNavigation(to: "room303")
        model.simulator.move(.north)
        XCTAssertNil(model.navProgress)
    }

    func testProgressFraction() {
        let p = NavigationSession.Progress(stepsToTurn: 2, turn: .left, walked: 5, total: 10, offRouteSteps: 0)
        XCTAssertEqual(p.fraction, 0.5, accuracy: 0.0001)
        let empty = NavigationSession.Progress(stepsToTurn: 0, turn: .arrive, walked: 0, total: 0, offRouteSteps: 0)
        XCTAssertEqual(empty.fraction, 0)
    }
}
