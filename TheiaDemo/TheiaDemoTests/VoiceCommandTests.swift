import XCTest
@testable import TheiaDemo

/// Voice commands during navigation (typed or simulated voice in tests; the Mac microphone in the app).
@MainActor
final class VoiceCommandTests: XCTestCase {
    private func makeModel() throws -> DemoModel {
        DemoModel(
            building: try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self)),
            radioProfile: .noiseless
        )
    }

    func testMatcherRecognizesWhereAmI() throws {
        let matcher = DestinationMatcher(building: try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self)))
        XCTAssertEqual(matcher.match("Where am I?"), .command(.whereAmI))
        XCTAssertEqual(matcher.match("repeat that"), .command(.repeatLast))
    }

    func testWhereAmIDuringNavigation() throws {
        let model = try makeModel()
        model.startNavigation(to: "room303")
        model.simulator.move(.north)
        model.simulator.move(.north)
        model.handleNavigationVoice("where am I")
        XCTAssertTrue(model.lastSpoken.hasPrefix("You are near Restroom."), model.lastSpoken)
        XCTAssertTrue(model.lastSpoken.lowercased().contains("turn left"), model.lastSpoken)
    }

    func testStopAndEmergencyByVoice() throws {
        let model = try makeModel()
        model.startNavigation(to: "room303")
        model.handleNavigationVoice("emergency")
        XCTAssertEqual(model.emergency, .help)
        model.closeEmergency()
        model.handleNavigationVoice("stop")
        XCTAssertEqual(model.navState, .idle)
        XCTAssertEqual(model.lastSpoken, "Navigation stopped.")
    }

    func testChangingDestinationByVoice() throws {
        let model = try makeModel()
        model.startNavigation(to: "room303")
        model.handleNavigationVoice("take me to room 302")
        XCTAssertEqual(model.navState, .navigating(destinationID: "room302"))
        XCTAssertTrue(model.log.entries.contains { $0.message == "Theia says: Changing destination to Room 302." })
    }

    func testUnknownVoiceCommandGivesHelp() throws {
        let model = try makeModel()
        model.startNavigation(to: "room303")
        model.handleNavigationVoice("banana")
        XCTAssertEqual(model.lastSpoken, "Say where am I, repeat, stop, or emergency.")
        XCTAssertEqual(model.navState, .navigating(destinationID: "room303"))
    }

    func testWhereAmIFromTheVoiceDestinationScreen() throws {
        let model = try makeModel()
        model.beginListening()
        model.handleSpokenText("where am I")
        XCTAssertEqual(model.page, .home)
        XCTAssertEqual(model.lastSpoken, "You are near Main Entrance.")
    }
}
