import XCTest
@testable import TheiaDemo

final class NavigationSessionTests: XCTestCase {
    private func makeSession() throws -> NavigationSession {
        NavigationSession(building: try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self)))
    }

    private let entrance = LocationEstimate(beaconID: "B01", point: GridPoint(x: 7, y: 26), locationID: "entrance", description: "Main Entrance")
    private let restroom = LocationEstimate(beaconID: "B02", point: GridPoint(x: 7, y: 24), locationID: "restroom", description: "Restroom")
    private let cross = LocationEstimate(beaconID: "B05", point: GridPoint(x: 7, y: 14), locationID: "cross", description: "Hallway Junction")
    private let room303 = LocationEstimate(beaconID: "B09", point: GridPoint(x: 1, y: 14), locationID: "room303", description: "Room 303")

    private let pillarW = LocationEstimate(beaconID: "B10", point: GridPoint(x: 9, y: 14), locationID: "pillar_w", description: "West of pillar")
    private let pillarEN = LocationEstimate(beaconID: "B12", point: GridPoint(x: 11, y: 12), locationID: "pillar_en", description: "Pillar bypass east")
    private let pillarText = "Pillar ahead. Take 2 steps to the left. Then turn right."

    func testStartSpeaksFirstInstruction() throws {
        let session = try makeSession()
        let outputs = session.start(destinationID: "room303", estimate: entrance, hasValidLocation: true)
        XCTAssertTrue(outputs.contains(.speak("Walk 12 steps. Then turn left.")))
        XCTAssertEqual(session.state, .navigating(destinationID: "room303"))
        XCTAssertEqual(session.currentInstruction?.text, "Walk 12 steps. Then turn left.")
        XCTAssertFalse(session.remainingCells.isEmpty)
    }

    func testProgressUpdatesAndNoDuplicateSpeech() throws {
        let session = try makeSession()
        _ = session.start(destinationID: "room303", estimate: entrance, hasValidLocation: true)
        XCTAssertEqual(session.locationChanged(restroom), [.speak("Walk 10 steps. Then turn left.")])
        XCTAssertEqual(session.locationChanged(restroom), [])
        XCTAssertEqual(session.locationChanged(cross), [.speak("Walk 6 steps. You will arrive at Room 303.")])
    }

    func testArrivalIsDetectedFromEstimate() throws {
        let session = try makeSession()
        _ = session.start(destinationID: "room303", estimate: entrance, hasValidLocation: true)
        let outputs = session.locationChanged(room303)
        XCTAssertTrue(outputs.contains(.speak("You have arrived at Room 303.")))
        XCTAssertEqual(session.state, .arrived(destinationID: "room303"))
        XCTAssertNil(session.currentInstruction)
        XCTAssertEqual(session.repeatInstruction(), [.speak("You have arrived at Room 303.")])
    }

    func testRepeatWhileNavigating() throws {
        let session = try makeSession()
        _ = session.start(destinationID: "room303", estimate: entrance, hasValidLocation: true)
        XCTAssertEqual(session.repeatInstruction(), [.speak("Walk 12 steps. Then turn left.")])
    }

    func testRepeatWhenIdle() throws {
        let session = try makeSession()
        XCTAssertEqual(
            session.repeatInstruction(),
            [.speak("Where do you want to go? Speak a room name, or browse the room list.")]
        )
    }

    func testStopReturnsToIdle() throws {
        let session = try makeSession()
        XCTAssertEqual(session.stop(), [])
        _ = session.start(destinationID: "room303", estimate: entrance, hasValidLocation: true)
        XCTAssertEqual(session.stop(), [.speak("Navigation stopped.")])
        XCTAssertEqual(session.state, .idle)
        XCTAssertNil(session.route)
        XCTAssertTrue(session.remainingCells.isEmpty)
    }

    func testStartWithoutLocationWaitsThenNavigates() throws {
        let session = try makeSession()
        let outputs = session.start(destinationID: "room303", estimate: nil, hasValidLocation: false)
        XCTAssertEqual(outputs, [.speak("Finding your current location. Please wait and stay where you are.")])
        XCTAssertEqual(session.state, .findingLocation(destinationID: "room303"))
        let next = session.locationChanged(entrance)
        XCTAssertTrue(next.contains(.speak("Walk 12 steps. Then turn left.")))
        XCTAssertEqual(session.state, .navigating(destinationID: "room303"))
    }

    func testStartAtDestinationArrivesImmediately() throws {
        let session = try makeSession()
        let outputs = session.start(destinationID: "entrance", estimate: entrance, hasValidLocation: true)
        XCTAssertTrue(outputs.contains(.speak("You have arrived at Main Entrance.")))
        XCTAssertEqual(session.state, .arrived(destinationID: "entrance"))
    }

    func testUnknownDestinationFails() throws {
        let session = try makeSession()
        _ = session.start(destinationID: "nowhere", estimate: entrance, hasValidLocation: true)
        XCTAssertEqual(session.state, .failed("Unknown destination"))
    }

    func testNoRouteFails() {
        let a = Location(id: "a", name: "Room A", kind: .room, point: GridPoint(x: 0, y: 0), isDestination: true, aliases: [])
        let b = Location(id: "b", name: "Room B", kind: .room, point: GridPoint(x: 5, y: 0), isDestination: true, aliases: [])
        let building = Building(
            name: "Tiny", width: 6, height: 1, areas: [], locations: [a, b],
            connections: [], beacons: [], obstacles: []
        )
        let session = NavigationSession(building: building)
        let estimate = LocationEstimate(beaconID: "B1", point: a.point, locationID: "a", description: "Room A")
        let outputs = session.start(destinationID: "b", estimate: estimate, hasValidLocation: true)
        XCTAssertEqual(session.state, .failed("No route to Room B"))
        XCTAssertTrue(outputs.contains(.speak("No route to Room B. Choose another destination.")))
    }

    func testObstacleAnnouncedOnceAtPillar() throws {
        let session = try makeSession()
        _ = session.start(destinationID: "room310", estimate: cross, hasValidLocation: true)
        XCTAssertNil(session.activeObstacle)
        let outputs = session.locationChanged(pillarW)
        XCTAssertEqual(outputs, [.log("Obstacle ahead: Support pillar (simulated)"), .speak(pillarText)])
        XCTAssertEqual(session.activeObstacle?.id, "P1")
        XCTAssertEqual(session.currentInstruction?.text, pillarText)
        XCTAssertEqual(session.locationChanged(pillarW), [])
        XCTAssertEqual(session.activeObstacle?.id, "P1")
    }

    func testObstacleClearsAtBypassCorner() throws {
        let session = try makeSession()
        _ = session.start(destinationID: "room310", estimate: cross, hasValidLocation: true)
        _ = session.locationChanged(pillarW)
        XCTAssertEqual(session.locationChanged(pillarEN), [.speak("Walk 2 steps. Then turn left.")])
        XCTAssertNil(session.activeObstacle)
    }

    func testRepeatWhileObstacleActiveSpeaksGuidance() throws {
        let session = try makeSession()
        _ = session.start(destinationID: "room310", estimate: cross, hasValidLocation: true)
        _ = session.locationChanged(pillarW)
        XCTAssertEqual(session.repeatInstruction(), [.speak(pillarText)])
    }

    func testNoObstacleWhenWalkingAwayWest() throws {
        let session = try makeSession()
        _ = session.start(destinationID: "room303", estimate: entrance, hasValidLocation: true)
        let outputs = session.locationChanged(pillarW)
        XCTAssertNil(session.activeObstacle)
        XCTAssertFalse(outputs.contains(.log("Obstacle ahead: Support pillar (simulated)")))
    }

    func testObstacleStateClearsOnStopAndReannouncesNextTrip() throws {
        let session = try makeSession()
        _ = session.start(destinationID: "room310", estimate: cross, hasValidLocation: true)
        _ = session.locationChanged(pillarW)
        _ = session.stop()
        XCTAssertNil(session.activeObstacle)
        _ = session.start(destinationID: "room310", estimate: cross, hasValidLocation: true)
        XCTAssertTrue(session.locationChanged(pillarW).contains(.speak(pillarText)))
    }

    // MARK: Signal loss

    func testSignalLostWhileNavigatingPauses() throws {
        let session = try makeSession()
        _ = session.start(destinationID: "room303", estimate: entrance, hasValidLocation: true)
        let outputs = session.signalLost()
        XCTAssertEqual(session.state, .locationLost(destinationID: "room303"))
        XCTAssertTrue(outputs.contains(.speak(NavigationSession.lostText)))
        XCTAssertNotNil(session.currentInstruction)
    }

    func testRepeatWhileLostSpeaksLostText() throws {
        let session = try makeSession()
        _ = session.start(destinationID: "room303", estimate: entrance, hasValidLocation: true)
        _ = session.signalLost()
        XCTAssertEqual(session.repeatInstruction(), [.speak(NavigationSession.lostText)])
    }

    func testSignalRestoredResumesNavigation() throws {
        let session = try makeSession()
        _ = session.start(destinationID: "room303", estimate: entrance, hasValidLocation: true)
        _ = session.signalLost()
        let outputs = session.signalRestored(estimate: cross, hasValidLocation: true)
        XCTAssertEqual(session.state, .navigating(destinationID: "room303"))
        XCTAssertEqual(outputs.first, .log("Location restored, navigation resumed"))
        XCTAssertEqual(outputs.dropFirst().first, .speak("Location found. Resuming navigation."))
        XCTAssertEqual(outputs.last, .speak("Walk 6 steps. You will arrive at Room 303."))
    }

    func testSignalRestoredWithoutValidLocationFindsLocation() throws {
        let session = try makeSession()
        _ = session.start(destinationID: "room303", estimate: entrance, hasValidLocation: true)
        _ = session.signalLost()
        _ = session.signalRestored(estimate: nil, hasValidLocation: false)
        XCTAssertEqual(session.state, .findingLocation(destinationID: "room303"))
    }

    func testLocationChangedWhileLostArrivesAtDestination() throws {
        let session = try makeSession()
        _ = session.start(destinationID: "room303", estimate: entrance, hasValidLocation: true)
        _ = session.signalLost()
        let outputs = session.locationChanged(room303)
        XCTAssertEqual(session.state, .arrived(destinationID: "room303"))
        XCTAssertTrue(outputs.contains(.speak("You have arrived at Room 303.")))
    }

    func testSignalLostWhileIdleDoesNothing() throws {
        let session = try makeSession()
        XCTAssertEqual(session.signalLost(), [])
        XCTAssertEqual(session.state, .idle)
    }

    func testStopFromLostReturnsToIdle() throws {
        let session = try makeSession()
        _ = session.start(destinationID: "room303", estimate: entrance, hasValidLocation: true)
        _ = session.signalLost()
        XCTAssertEqual(session.stop(), [.speak("Navigation stopped.")])
        XCTAssertEqual(session.state, .idle)
    }
}
