import XCTest
@testable import TheiaDemo

final class FallAlertTests: XCTestCase {
    func testTriggerStartsCountdown() {
        let alert = FallAlert()
        let outputs = alert.trigger()
        XCTAssertEqual(alert.state, .counting(remaining: 30))
        XCTAssertTrue(outputs.contains(.log("Fall detected (simulated)")))
    }

    func testTriggerTwiceReturnsNothingTheSecondTime() {
        let alert = FallAlert()
        _ = alert.trigger()
        XCTAssertEqual(alert.trigger(), [])
        XCTAssertEqual(alert.state, .counting(remaining: 30))
    }

    func testWarningAtTenSecondsLeft() {
        let alert = FallAlert()
        _ = alert.trigger()
        var last: [NavigationSession.Output] = []
        for _ in 0..<20 { last = alert.tick() }
        XCTAssertEqual(alert.state, .counting(remaining: 10))
        XCTAssertEqual(last, [.speak("Opening the phone in 10 seconds.")])
    }

    func testEscalatesAfterThirtySeconds() {
        let alert = FallAlert()
        _ = alert.trigger()
        var last: [NavigationSession.Output] = []
        for _ in 0..<30 { last = alert.tick() }
        XCTAssertEqual(alert.state, .escalated(reason: "No response in 30 seconds"))
        XCTAssertTrue(last.contains(.speak("Opening the phone. You complete the call.")))
        XCTAssertEqual(alert.tick(), [])
    }

    func testImOkayCancelsAndStopsTicking() {
        let alert = FallAlert()
        _ = alert.trigger()
        _ = alert.tick()
        let outputs = alert.imOkay()
        XCTAssertEqual(alert.state, .cancelled)
        XCTAssertTrue(outputs.contains(.speak("Glad you are okay. Alert cancelled.")))
        XCTAssertEqual(alert.tick(), [])
        XCTAssertEqual(alert.state, .cancelled)
    }

    func testCallNowEscalates() {
        let alert = FallAlert()
        _ = alert.trigger()
        _ = alert.callNow()
        XCTAssertEqual(alert.state, .escalated(reason: "Call for help pressed"))
    }

    func testResetReturnsToIdle() {
        let alert = FallAlert()
        _ = alert.trigger()
        alert.reset()
        XCTAssertEqual(alert.state, .idle)
        XCTAssertEqual(alert.imOkay(), [])
    }
}
