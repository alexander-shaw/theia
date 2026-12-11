import XCTest
@testable import TheiaDemo

@MainActor
final class UserSettingsTests: XCTestCase {
    private func building() throws -> Building {
        try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self))
    }

    func testDistancePhrases() {
        XCTAssertEqual(DistanceUnit.steps.phrase(steps: 1), "1 step")
        XCTAssertEqual(DistanceUnit.steps.phrase(steps: 12), "12 steps")
        XCTAssertEqual(DistanceUnit.feet.phrase(steps: 12), "30 feet")
        XCTAssertEqual(DistanceUnit.feet.phrase(steps: 0), "1 foot")
        XCTAssertEqual(DistanceUnit.meters.phrase(steps: 12), "9 meters")
        XCTAssertEqual(DistanceUnit.meters.phrase(steps: 1), "1 meter")
    }

    func testContactNeedsANameAndANumber() {
        XCTAssertTrue(EmergencyContact(name: "Sam", phone: "555-0100").isValid)
        XCTAssertFalse(EmergencyContact(name: " ", phone: "555-0100").isValid)
        XCTAssertFalse(EmergencyContact(name: "Sam", phone: "ab").isValid)
    }

    func testDeviceStoreRoundTripsAndErases() throws {
        let suite = "theia.tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = DeviceSettingsStore(defaults: defaults)
        XCTAssertNil(store.load())
        var settings = UserSettings.configured
        settings.units = .meters
        store.save(settings)
        XCTAssertEqual(store.load(), settings)
        store.erase()
        XCTAssertNil(store.load())
    }

    func testFreshInstallStartsAtFirstRun() throws {
        let model = DemoModel(building: try building(), settingsStore: InMemorySettingsStore())
        XCTAssertEqual(model.settings, .firstRun)
    }

    func testChangingUnitsSavesAndChangesSpokenDirections() throws {
        let store = InMemorySettingsStore(.configured)
        let model = DemoModel(building: try building(), settingsStore: store)
        model.updateSettings { $0.units = .feet }
        XCTAssertEqual(store.saved?.units, .feet)
        model.startNavigation(to: "room303")
        XCTAssertEqual(model.lastSpoken, "Walk 30 feet. Then turn left.")
    }

    func testLanguageSettingReachesTheVoice() throws {
        let speaker = RecordingSpeaker()
        let model = DemoModel(building: try building(), speaker: speaker)
        model.updateSettings { $0.language = .englishUK }
        XCTAssertEqual(speaker.language, "en-GB")
    }
}
