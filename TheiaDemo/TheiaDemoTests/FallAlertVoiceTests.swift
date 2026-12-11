import XCTest
@testable import TheiaDemo

/// Spoken replies on the fall alert (WRS Scenario 2, FR-14).
@MainActor
final class FallAlertVoiceTests: XCTestCase {
    private func makeModel() throws -> DemoModel {
        DemoModel(building: try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self)))
    }

    func testRepliesAreUnderstood() {
        XCTAssertEqual(DestinationMatcher.fallAlertReply("I'm okay"), .okay)
        XCTAssertEqual(DestinationMatcher.fallAlertReply("I am fine"), .okay)
        XCTAssertEqual(DestinationMatcher.fallAlertReply("ok"), .okay)
        XCTAssertEqual(DestinationMatcher.fallAlertReply("Call for help"), .callForHelp)
        XCTAssertEqual(DestinationMatcher.fallAlertReply("help"), .callForHelp)
        XCTAssertEqual(DestinationMatcher.fallAlertReply("pizza"), .unclear)
    }

    /// A negative or mixed reply must never cancel the alert.
    func testNegativeRepliesCallForHelpInsteadOfCancelling() {
        XCTAssertEqual(DestinationMatcher.fallAlertReply("I'm not okay"), .callForHelp)
        XCTAssertEqual(DestinationMatcher.fallAlertReply("I can't get up"), .callForHelp)
        XCTAssertEqual(DestinationMatcher.fallAlertReply("okay I'm hurt"), .callForHelp)
        XCTAssertEqual(DestinationMatcher.fallAlertReply("no"), .callForHelp)
    }

    func testSayingImOkayCancelsTheAlert() throws {
        let model = try makeModel()
        model.simulateFall()
        model.handleFallAlertVoice("I'm okay")
        XCTAssertNil(model.emergency)
        XCTAssertEqual(model.fallAlert.state, .idle)
        XCTAssertEqual(model.lastSpoken, "Glad you are okay. Alert cancelled.")
    }

    func testSayingCallForHelpOpensThePhone() throws {
        let model = try makeModel()
        model.simulateFall()
        model.handleFallAlertVoice("call for help")
        XCTAssertEqual(model.emergency, .phone(reason: "Call for help pressed"))
        XCTAssertEqual(model.lastSpoken, "Opening the phone. You complete the call.")
    }

    func testUnclearReplyKeepsTheCountdownRunning() throws {
        let model = try makeModel()
        model.simulateFall()
        model.advanceFallCountdown()
        model.handleFallAlertVoice("pizza")
        XCTAssertEqual(model.emergency, .fallAlert)
        XCTAssertEqual(model.fallAlert.state, .counting(remaining: 29))
        XCTAssertEqual(model.lastSpoken, "Say I'm okay, or call for help. Opening the phone in 29 seconds.")
    }

    func testVoiceIsIgnoredWhenNoAlertIsCounting() throws {
        let model = try makeModel()
        model.handleFallAlertVoice("call for help")
        XCTAssertNil(model.emergency)
    }

    /// After Emergency help > Go back, only "I'm okay" still cancels.
    func testVoiceStillWorksAfterReturningFromEmergencyHelp() throws {
        let model = try makeModel()
        model.simulateFall()
        model.openEmergencyHelp()
        model.handleFallAlertVoice("I'm okay")
        XCTAssertEqual(model.emergency, .help, "Voice replies apply only on the fall alert screen")
        model.closeEmergency()
        XCTAssertEqual(model.emergency, .fallAlert)
        model.handleFallAlertVoice("I'm okay")
        XCTAssertNil(model.emergency)
    }
}
