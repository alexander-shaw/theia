import XCTest
@testable import TheiaDemo

@MainActor
final class DemoModelTests: XCTestCase {
    private func makeModel() throws -> DemoModel {
        DemoModel(building: try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self)))
    }

    func testModelExposesBuildingAndStartupReading() throws {
        let model = try makeModel()
        XCTAssertEqual(model.building.destinations.count, 7)
        XCTAssertEqual(model.log.entries.map(\.kind), [.beacon, .location])
        XCTAssertEqual(model.theiaEstimate?.description, "Main Entrance")
        XCTAssertEqual(model.theiaStatus, .located)
        XCTAssertEqual(model.activeBeaconIDs, ["B01"])
    }

    func testWalkingUpdatesTheiaEstimateFromBeacons() throws {
        let model = try makeModel()
        model.simulator.move(.north)
        model.simulator.move(.north)
        XCTAssertEqual(model.theiaEstimate?.description, "Restroom")
        XCTAssertTrue(model.log.entries.contains { $0.message == "Theia location: Restroom (B02)" })
    }

    func testBetweenBeaconsKeepsLastLocation() throws {
        let model = try makeModel()
        model.simulator.reset(to: "coffee")
        XCTAssertEqual(model.theiaEstimate?.description, "Coffee Shop")
        model.simulator.move(.north)
        model.simulator.move(.north)
        XCTAssertEqual(model.theiaStatus, .betweenBeacons)
        XCTAssertEqual(model.theiaEstimate?.description, "Coffee Shop")
        XCTAssertTrue(model.activeBeaconIDs.isEmpty)
    }

    func testSignalLossAndRestore() throws {
        let model = try makeModel()
        model.setSignal(available: false)
        XCTAssertEqual(model.theiaStatus, .lost)
        XCTAssertTrue(model.log.entries.contains { $0.message == "Signal loss simulated" })
        model.setSignal(available: true)
        XCTAssertNotEqual(model.theiaStatus, .lost)
        XCTAssertTrue(model.log.entries.contains { $0.message == "Location signal restored" })
    }

    func testInjectUnknownBeaconIsIgnored() throws {
        let model = try makeModel()
        model.injectUnknownBeacon()
        XCTAssertTrue(model.log.entries.contains { $0.message.contains("Unknown beacon B99") })
        XCTAssertEqual(model.theiaEstimate?.description, "Main Entrance")
    }

    func testStartNavigationSpeaksFirstInstruction() throws {
        let model = try makeModel()
        model.startNavigation(to: "room303")
        XCTAssertEqual(model.navState, .navigating(destinationID: "room303"))
        XCTAssertEqual(model.lastSpoken, "Walk 12 steps. Then turn left.")
        XCTAssertEqual((model.speaker as? RecordingSpeaker)?.spoken, ["Walk 12 steps. Then turn left."])
        XCTAssertEqual(model.navInstruction, "Walk 12 steps. Then turn left.")
        XCTAssertFalse(model.navRouteCells.isEmpty)
    }

    func testWalkingTheRouteReachesArrival() throws {
        let model = try makeModel()
        model.startNavigation(to: "room303")
        model.simulator.setAutoPath(model.navRouteCells)
        var steps = 0
        while model.simulator.stepAlongPath() && steps < 200 { steps += 1 }
        XCTAssertEqual(model.navState, .arrived(destinationID: "room303"))
        XCTAssertEqual(model.lastSpoken, "You have arrived at Room 303.")
    }

    func testStopNavigationReturnsToIdle() throws {
        let model = try makeModel()
        model.startNavigation(to: "room303")
        model.stopNavigation()
        XCTAssertEqual(model.navState, .idle)
        XCTAssertEqual(model.lastSpoken, "Navigation stopped.")
    }

    func testPageDefaultsToHomeAndFinishNavigationResets() throws {
        let model = try makeModel()
        XCTAssertEqual(model.page, .home)
        model.page = .destinations
        model.startNavigation(to: "room303")
        model.finishNavigation()
        XCTAssertEqual(model.navState, .idle)
        XCTAssertEqual(model.page, .home)
        XCTAssertNil(model.navInstruction)
        XCTAssertTrue(model.navRouteCells.isEmpty)
    }

    func testSayRecordsSpeech() throws {
        let model = try makeModel()
        model.say("Room 303 selected.")
        XCTAssertEqual(model.lastSpoken, "Room 303 selected.")
        XCTAssertTrue(model.log.entries.contains { $0.kind == .speech && $0.message == "Theia says: Room 303 selected." })
    }

    func testSpokenRoomGoesToConfirmation() throws {
        let model = try makeModel()
        model.beginListening()
        XCTAssertEqual(model.page, .listening)
        model.handleSpokenText("take me to room three oh three")
        XCTAssertEqual(model.page, .confirm("room303"))
        XCTAssertTrue(model.lastSpoken.contains("Room 303"))
    }

    func testUnrecognizedSpeechGoesToRetry() throws {
        let model = try makeModel()
        model.handleSpokenText("pizza")
        XCTAssertEqual(model.page, .notUnderstood("pizza"))
        XCTAssertTrue(model.lastSpoken.contains("didn't catch"))
    }

    func testConfirmStartsNavigation() throws {
        let model = try makeModel()
        model.confirmDestination("room303")
        XCTAssertEqual(model.page, .home)
        XCTAssertNotEqual(model.navState, .idle)
    }

    func testSpokenCancelReturnsHome() throws {
        let model = try makeModel()
        model.beginListening()
        model.handleSpokenText("cancel")
        XCTAssertEqual(model.page, .home)
        XCTAssertEqual(model.lastSpoken, "Cancelled.")
    }

    func testSignalLossPausesAndRestoreResumesNavigation() throws {
        let model = try makeModel()
        model.startNavigation(to: "room303")
        model.setSignal(available: false)
        XCTAssertEqual(model.navState, .locationLost(destinationID: "room303"))
        XCTAssertEqual(model.lastSpoken, NavigationSession.lostText)
        model.setSignal(available: true)
        XCTAssertEqual(model.navState, .navigating(destinationID: "room303"))
    }

    func testSimulateFallShowsAlertAndEscalatesAfterThirtyTicks() throws {
        let model = try makeModel()
        model.simulateFall()
        XCTAssertEqual(model.emergency, .fallAlert)
        XCTAssertEqual(model.fallSecondsLeft, 30)
        for _ in 0..<30 { model.advanceFallCountdown() }
        XCTAssertEqual(model.emergency, .phone(reason: "No response in 30 seconds"))
        model.closeEmergency()
        XCTAssertNil(model.emergency)
    }

    func testImOkayCancelsFallAlert() throws {
        let model = try makeModel()
        model.simulateFall()
        model.imOkay()
        XCTAssertNil(model.emergency)
        XCTAssertEqual(model.lastSpoken, "Glad you are okay. Alert cancelled.")
    }

    func testSayingEmergencyOnSpeakDestinationOpensEmergencyHelp() throws {
        let model = try makeModel()
        model.beginListening()
        model.handleSpokenText("emergency")
        XCTAssertEqual(model.emergency, .help)
        XCTAssertEqual(model.page, .home)
    }

    func testGoingBackFromEmergencyHelpKeepsTheFallCountdownRunning() throws {
        let model = try makeModel()
        model.simulateFall()
        for _ in 0..<5 { model.advanceFallCountdown() }
        model.openEmergencyHelp()
        XCTAssertEqual(model.emergency, .help)
        model.closeEmergency()
        XCTAssertEqual(model.emergency, .fallAlert)
        XCTAssertEqual(model.fallAlert.state, .counting(remaining: 25))
        for _ in 0..<25 { model.advanceFallCountdown() }
        XCTAssertEqual(model.emergency, .phone(reason: "No response in 30 seconds"))
    }

    func testEmergencyHelpToPhoneAndBack() throws {
        let model = try makeModel()
        model.startNavigation(to: "room303")
        model.openEmergencyHelp()
        XCTAssertEqual(model.emergency, .help)
        model.callForHelp()
        XCTAssertEqual(model.emergency, .phone(reason: "Call for help pressed"))
        model.closeEmergency()
        XCTAssertNil(model.emergency)
        XCTAssertEqual(model.navState, .navigating(destinationID: "room303"))
    }
}
