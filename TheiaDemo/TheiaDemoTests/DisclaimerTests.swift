import XCTest
@testable import TheiaDemo

/// Prototype, privacy, HIPAA and medical disclaimer (Phase II Specification, section II).
@MainActor
final class DisclaimerTests: XCTestCase {
    private func makeModel(_ store: InMemorySettingsStore) throws -> DemoModel {
        DemoModel(
            building: try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self)),
            settingsStore: store
        )
    }

    func testStatesEveryRequiredPoint() {
        let text = Disclaimer.statements.joined(separator: " ")
        XCTAssertTrue(text.contains("educational prototype"))
        XCTAssertTrue(text.contains("not a medical device"))
        XCTAssertTrue(text.contains("not a HIPAA-covered entity"))
        XCTAssertTrue(text.contains("cannot guarantee that a fall is detected or that an emergency call connects"))
        XCTAssertTrue(text.contains("stay on this device"))
        XCTAssertTrue(Disclaimer.spoken.contains("not a HIPAA-covered service"))
        XCTAssertTrue(Disclaimer.spoken.contains("Say I understand"))
    }

    func testShownAndSpokenOnFirstLaunchUntilAcknowledged() throws {
        let store = InMemorySettingsStore()
        let model = try makeModel(store)
        XCTAssertTrue(model.showsDisclaimer)
        model.announceDisclaimerIfNeeded()
        XCTAssertEqual(model.lastSpoken, Disclaimer.spoken)

        model.acceptDisclaimer()
        XCTAssertFalse(model.showsDisclaimer)
        XCTAssertEqual(store.saved?.disclaimerAccepted, true, "Acknowledged once, saved on the device")

        let relaunched = try makeModel(store)
        XCTAssertFalse(relaunched.showsDisclaimer, "Not shown again on the next launch")
    }

    func testNotSpokenWhenAlreadyAcknowledged() throws {
        let model = try makeModel(InMemorySettingsStore(.configured))
        model.announceDisclaimerIfNeeded()
        XCTAssertEqual(model.lastSpoken, "")
    }

    func testReachableAgainFromHome() throws {
        let model = try makeModel(InMemorySettingsStore(.configured))
        model.showDisclaimer()
        XCTAssertTrue(model.showsDisclaimer)
        XCTAssertEqual(model.lastSpoken, Disclaimer.spoken)
        model.acceptDisclaimer()
        XCTAssertFalse(model.showsDisclaimer)
    }

    func testPresenterCanShowTheFirstLaunchDisclaimerAgain() throws {
        let store = InMemorySettingsStore(.configured)
        let model = try makeModel(store)
        model.startNavigation(to: "room303")
        model.resetDisclaimer()
        XCTAssertTrue(model.showsDisclaimer)
        XCTAssertEqual(model.navState, .idle)
        XCTAssertEqual(store.saved?.disclaimerAccepted, false)
        XCTAssertEqual(store.saved?.contact, UserSettings.configured.contact, "Other settings are kept")
    }
}
