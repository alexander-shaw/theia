import XCTest
@testable import TheiaDemo

/// End-to-end checks of the four Phase I TO-BE scenarios, driven the same way the presenter drives the demo.
@MainActor
final class ScenarioTests: XCTestCase {
    private func makeModel() throws -> DemoModel {
        DemoModel(building: try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self)))
    }

    private func spoken(_ model: DemoModel) -> [String] {
        model.log.entries.filter { $0.kind == .speech }.map(\.message)
    }

    /// Follows Theia's planned route one step at a time until arrival (at most `limit` steps).
    private func followRoute(_ model: DemoModel, limit: Int = 60) {
        model.simulator.setAutoPath(model.navRouteCells)
        for _ in 0..<limit {
            if case .arrived = model.navState { return }
            if !model.simulator.stepAlongPath() { return }
        }
    }

    /// Scenario 1 (Stevie): step-by-step directions to a classroom, arrival from beacon events.
    func testScenario1ClassroomDirections() throws {
        let model = try makeModel()
        model.simulator.reset(to: "restroom")
        model.startNavigation(to: "room303")
        XCTAssertEqual(model.lastSpoken, "Walk 10 steps. Then turn left.")
        followRoute(model)
        XCTAssertEqual(model.navState, .arrived(destinationID: "room303"))
        XCTAssertEqual(model.lastSpoken, "You have arrived at Room 303.")
    }

    /// Scenario 2 (Mary): fall alert countdown; "I'm okay" cancels and navigation carries on.
    func testScenario2FallAlertDuringNavigation() throws {
        let model = try makeModel()
        model.startNavigation(to: "room303")
        model.simulateFall()
        XCTAssertEqual(model.emergency, .fallAlert)
        for _ in 0..<5 { model.advanceFallCountdown() }
        XCTAssertEqual(model.fallSecondsLeft, 25)
        model.imOkay()
        XCTAssertNil(model.emergency)
        XCTAssertEqual(model.navState, .navigating(destinationID: "room303"))
    }

    /// Scenario 3 (Bob): guidance around the known pillar on the way to Meeting Room 310.
    func testScenario3PillarGuidance() throws {
        let model = try makeModel()
        model.startNavigation(to: "room310")
        followRoute(model)
        XCTAssertTrue(spoken(model).contains("Theia says: Pillar ahead. Take 2 steps to the left. Then turn right."))
        XCTAssertEqual(model.navState, .arrived(destinationID: "room310"))
    }

    /// Scenario 4 (Laura): voice destination, misheard input, retry, confirmation.
    func testScenario4VoiceDestinationWithRetry() throws {
        let model = try makeModel()
        model.beginListening()
        model.handleSpokenText("pizza")
        XCTAssertEqual(model.page, .notUnderstood("pizza"))
        model.beginListening()
        model.handleSpokenText("Room 303")
        XCTAssertEqual(model.page, .confirm("room303"))
        model.confirmDestination("room303")
        XCTAssertEqual(model.navState, .navigating(destinationID: "room303"))
        XCTAssertTrue(model.lastSpoken.hasPrefix("Walk"))
    }

    /// NFR-03: supported actions give spoken feedback right away (synchronously), well within five seconds.
    func testUserActionsGiveImmediateSpokenFeedback() throws {
        let model = try makeModel()
        let actions: [(String, () -> Void)] = [
            ("start navigation", { model.startNavigation(to: "room301") }),
            ("repeat", { model.repeatInstruction() }),
            ("signal loss", { model.setSignal(available: false) }),
            ("signal restored", { model.setSignal(available: true) }),
            ("stop", { model.stopNavigation() }),
            ("emergency help", { model.openEmergencyHelp() }),
            ("close emergency", { model.closeEmergency() }),
            ("spoken room", { model.handleSpokenText("coffee shop") }),
        ]
        for (name, action) in actions {
            let before = spoken(model).count
            action()
            if name == "close emergency" { continue }
            XCTAssertGreaterThan(spoken(model).count, before, "No spoken feedback for \(name)")
        }
    }
}
