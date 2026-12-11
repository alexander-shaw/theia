import XCTest
@testable import TheiaDemo

/// The four final demo scenarios, run exactly as the README's demo script describes them: the two-floor demo
/// building, the live noisy radio scanning between key presses, and the presenter pressing the key the hint shows.
@MainActor
final class LiveScenarioTests: XCTestCase {
    private func liveModel() throws -> (DemoModel, RecordingSpeaker) {
        let speaker = RecordingSpeaker()
        let model = DemoModel(
            building: try BuildingLoader.load(bundle: Bundle(for: EventLog.self)),
            speaker: speaker,
            radioProfile: .standard
        )
        return (model, speaker)
    }

    private func reset(_ model: DemoModel, to start: String) {
        model.simulator.reset(to: start)
        for _ in 0..<15 { model.scanNow() }
    }

    /// One presenter key press along the hint, then two scans (0.4 s).
    @discardableResult
    private func pressHintedKey(_ model: DemoModel) -> Bool {
        switch model.keyHint {
        case .walk(let direction): model.handleKey(.walk(direction))
        case .ride: model.handleKey(.ride)
        case .none: return false
        }
        model.scanNow()
        model.scanNow()
        return true
    }

    private func walkToArrival(_ model: DemoModel, limit: Int = 120) {
        for _ in 0..<limit {
            if case .arrived = model.navState { return }
            if !pressHintedKey(model) { model.scanNow() }
        }
    }

    private func spoken(_ speaker: RecordingSpeaker, since index: Int) -> [String] {
        Array(speaker.spoken[index...])
    }

    // MARK: Scenario 1: Stevie, voice destination and spoken directions

    func testScenario1StevieSpeaksRoom303AndArrives() throws {
        let (model, speaker) = try liveModel()
        reset(model, to: "restroom")
        model.beginListening()
        model.handleSpokenText("pizza")
        XCTAssertEqual(model.page, .notUnderstood("pizza"))
        model.beginListening()
        model.handleSpokenText("Room 303")
        XCTAssertEqual(model.page, .confirm("room303"))
        XCTAssertEqual(model.lastSpoken, "You said Room 303. Is this the room you want?")
        let start = speaker.spoken.count
        model.confirmDestination("room303")
        XCTAssertTrue(model.navState.isNavigating)
        XCTAssertEqual(model.lastSpoken, "Walk 5 steps through the door. Then turn left.")

        for _ in 0..<4 { pressHintedKey(model) }
        model.handleNavigationVoice("where am I")
        XCTAssertTrue(model.lastSpoken.hasPrefix("You are near"), model.lastSpoken)
        model.handleNavigationVoice("repeat")
        walkToArrival(model)

        let said = spoken(speaker, since: start)
        XCTAssertEqual(model.navState, .arrived(destinationID: "room303"), "\(said)")
        XCTAssertTrue(said.contains { $0.hasPrefix("In 3 steps, turn left") }, "\(said)")
        XCTAssertTrue(said.contains { $0.hasPrefix("Turn left now.") }, "\(said)")
        XCTAssertFalse(said.contains { $0.contains("Off route") }, "\(said)")
        XCTAssertEqual(said.last, "You have arrived at Room 303.")
    }

    // MARK: Scenario 2: Mary, fall alert with cancellation and handoff

    func testScenario2MaryCancelsByVoiceThenCallsForHelp() throws {
        let (model, speaker) = try liveModel()
        reset(model, to: "room302")
        model.startNavigation(to: "lab305")
        for _ in 0..<3 { pressHintedKey(model) }

        model.handleKey(.fall)
        XCTAssertEqual(model.emergency, .fallAlert)
        XCTAssertTrue(model.lastSpoken.hasPrefix("Fall detected. Are you okay?"), model.lastSpoken)
        model.advanceFallCountdown()
        model.handleFallAlertVoice("I'm okay")
        XCTAssertNil(model.emergency)
        XCTAssertTrue(model.navState.isNavigating, "navigation continues after I'm okay")

        // Going back from Emergency help keeps the countdown running.
        model.handleKey(.fall)
        model.openEmergencyHelp()
        model.closeEmergency()
        XCTAssertEqual(model.emergency, .fallAlert)
        guard case .counting = model.fallAlert.state else { return XCTFail("countdown stopped") }

        model.handleFallAlertVoice("call for help")
        guard case .phone = model.emergency else { return XCTFail("no phone handoff: \(String(describing: model.emergency))") }
        XCTAssertFalse(speaker.spoken.contains { $0.lowercased().contains("calling") }, "\(speaker.spoken)")
        model.closeEmergency()

        // No answer: the countdown runs out and the phone opens.
        model.handleKey(.fall)
        for _ in 0..<FallAlert.duration { model.advanceFallCountdown() }
        guard case .phone = model.emergency else { return XCTFail("countdown did not hand off") }
        for entry in model.log.entries {
            XCTAssertFalse(entry.message.contains("555-0100"), entry.message)
        }
    }

    // MARK: Scenario 3: Bob, known pillar

    func testScenario3BobIsGuidedAroundThePillar() throws {
        let (model, speaker) = try liveModel()
        reset(model, to: "entrance")
        let start = speaker.spoken.count
        model.startNavigation(to: "room310")
        var sawObstacleScreen = false
        for _ in 0..<80 {
            if case .arrived = model.navState { break }
            if model.navObstacle != nil { sawObstacleScreen = true }
            if !pressHintedKey(model) { model.scanNow() }
        }
        let said = spoken(speaker, since: start)
        XCTAssertTrue(sawObstacleScreen, "\(said)")
        XCTAssertTrue(said.contains { $0.hasPrefix("Pillar ahead.") && $0.contains("Take 2 steps to the left") }, "\(said)")
        XCTAssertFalse(said.contains { $0.contains("Off route") }, "\(said)")
        XCTAssertEqual(model.navState, .arrived(destinationID: "room310"), "\(said)")
        XCTAssertFalse(model.building.obstacles.contains { $0.point == model.simulator.position })
    }

    // MARK: Scenario 4: Laura, wrong turn and recalculation from Room 302 to Room 102

    func testScenario4LauraTurnsTheWrongWayAndIsRerouted() throws {
        let (model, speaker) = try liveModel()
        reset(model, to: "room302")
        let start = speaker.spoken.count
        model.startNavigation(to: "room102")
        XCTAssertEqual(model.lastSpoken, "Walk 5 steps through the door. Then turn right.")
        for _ in 0..<5 { pressHintedKey(model) }
        // Theia says turn right (west); Laura turns left (east) and keeps walking until Theia notices.
        for _ in 0..<8 where !speaker.spoken.contains("Off route. Recalculating.") {
            model.handleKey(.walk(.east))
            for _ in 0..<3 { model.scanNow() }
        }
        let afterWrongTurn = spoken(speaker, since: start)
        let offRoute = try XCTUnwrap(afterWrongTurn.firstIndex(of: "Off route. Recalculating."), "\(afterWrongTurn)")
        // The new route goes back west, so Theia tells her to turn around first.
        XCTAssertTrue(afterWrongTurn[offRoute + 1].hasPrefix("Turn around. Walk"), "\(afterWrongTurn)")
        walkToArrival(model)
        let said = spoken(speaker, since: start)
        XCTAssertTrue(said.contains { $0.contains("take the elevator down to Floor 1") }, "\(said)")
        XCTAssertTrue(said.contains { $0.hasPrefix("You are on Floor 1.") }, "\(said)")
        XCTAssertEqual(said.filter { $0 == "Off route. Recalculating." }.count, 1, "\(said)")
        XCTAssertEqual(model.navState, .arrived(destinationID: "room102"), "\(said)")
    }

    /// The presenter may press keys faster than Theia scans: the turn hint must not depend on key speed.
    func testScenario4TurnAroundHintAtAnyKeySpeed() throws {
        for scansPerPress in 0...3 {
            for eastSteps in [3, 4, 6] {
                let (model, speaker) = try liveModel()
                reset(model, to: "room302")
                model.startNavigation(to: "room102")
                for _ in 0..<5 {
                    model.handleKey(.walk(.south))
                    for _ in 0..<scansPerPress { model.scanNow() }
                }
                for _ in 0..<eastSteps {
                    model.handleKey(.walk(.east))
                    for _ in 0..<scansPerPress { model.scanNow() }
                }
                for _ in 0..<10 { model.scanNow() }
                let label = "scans \(scansPerPress), east \(eastSteps): \(speaker.spoken)"
                let offRoute = try XCTUnwrap(speaker.spoken.firstIndex(of: "Off route. Recalculating."), label)
                XCTAssertTrue(speaker.spoken[offRoute + 1].hasPrefix("Turn around. Walk"), label)
            }
        }
    }

    func testScenario4WrongRoomAndSignalLossStillArrive() throws {
        let (model, speaker) = try liveModel()
        reset(model, to: "room302")
        model.startNavigation(to: "room102")
        for _ in 0..<5 { pressHintedKey(model) }
        // Into the restroom across the hallway by mistake.
        for _ in 0..<4 {
            model.handleKey(.walk(.south))
            for _ in 0..<3 { model.scanNow() }
        }
        let offRoute = try XCTUnwrap(speaker.spoken.firstIndex(of: "Off route. Recalculating."), "\(speaker.spoken)")
        XCTAssertTrue(speaker.spoken[offRoute + 1].hasPrefix("Turn around."), "\(speaker.spoken)")

        model.setSignal(available: false)
        XCTAssertEqual(model.navState, .locationLost(destinationID: "room102"))
        XCTAssertTrue(model.lastSpoken.hasPrefix("Location lost."), model.lastSpoken)
        model.setSignal(available: true)
        for _ in 0..<5 { model.scanNow() }
        XCTAssertTrue(speaker.spoken.contains("Location found. Resuming navigation."), "\(speaker.spoken)")
        walkToArrival(model)
        XCTAssertEqual(model.navState, .arrived(destinationID: "room102"), "\(speaker.spoken)")
    }

    // MARK: First launch and privacy

    func testFirstLaunchDisclaimerThenSettingsWithoutLeakingTheContact() throws {
        let model = DemoModel(
            building: try BuildingLoader.load(bundle: Bundle(for: EventLog.self)),
            radioProfile: .standard,
            settingsStore: InMemorySettingsStore(nil)
        )
        model.announceDisclaimerIfNeeded()
        XCTAssertTrue(model.showsDisclaimer)
        model.acceptDisclaimer()
        XCTAssertFalse(model.showsDisclaimer)
        model.openSettings()
        model.setupEdit(.contact)
        model.setupContact(name: "Jordan Lee", phone: "555-0142")
        model.setupSave()
        model.handleKey(.fall)
        for _ in 0..<FallAlert.duration { model.advanceFallCountdown() }
        guard case .phone = model.emergency else { return XCTFail("no handoff") }
        for entry in model.log.entries {
            XCTAssertFalse(entry.message.contains("Jordan Lee"), entry.message)
            XCTAssertFalse(entry.message.contains("555-0142"), entry.message)
        }
    }
}
