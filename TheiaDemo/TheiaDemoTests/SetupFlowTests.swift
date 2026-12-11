import XCTest
@testable import TheiaDemo

/// Settings: language, distance unit and emergency contact, reviewed and changed by the user.
@MainActor
final class SetupFlowTests: XCTestCase {
    private func makeModel(_ store: InMemorySettingsStore = InMemorySettingsStore(.configured)) throws -> DemoModel {
        DemoModel(
            building: try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self)),
            settingsStore: store
        )
    }

    func testSettingsOpenAtTheReviewOfTheSavedValues() throws {
        let model = try makeModel()
        model.openSettings()
        XCTAssertEqual(model.setupStep, .review)
        XCTAssertEqual(model.setupDraft, .configured)
        XCTAssertTrue(model.lastSpoken.hasPrefix("Settings. Language: English (US). Distances in steps."))
    }

    func testEachChangeIsConfirmedAloudAndSavedOnlyOnSave() throws {
        let store = InMemorySettingsStore(.configured)
        let model = try makeModel(store)
        model.openSettings()

        model.setupEdit(.language)
        XCTAssertEqual(model.setupStep, .language)
        model.setupLanguage(.englishUK)
        XCTAssertEqual(model.setupStep, .review)
        XCTAssertTrue(model.lastSpoken.hasPrefix("Language set to English (UK)."))

        model.setupEdit(.units)
        model.setupUnits(.meters)
        XCTAssertTrue(model.lastSpoken.hasPrefix("Distances will be given in meters."))

        model.setupEdit(.contact)
        model.setupContact(name: "Alex Doe", phone: "555-0199")
        XCTAssertTrue(model.lastSpoken.hasPrefix("Emergency contact set to Alex Doe."))
        XCTAssertEqual(store.saveCount, 0, "Nothing is saved before Save settings")

        model.setupSave()
        XCTAssertNil(model.setupStep)
        XCTAssertEqual(store.saved?.language, .englishUK)
        XCTAssertEqual(store.saved?.units, .meters)
        XCTAssertEqual(store.saved?.contact, EmergencyContact(name: "Alex Doe", phone: "555-0199"))
        XCTAssertEqual(model.settings.units, .meters)
    }

    func testInvalidContactStaysOnTheContactStep() throws {
        let model = try makeModel()
        model.openSettings()
        model.setupEdit(.contact)
        model.setupContact(name: "", phone: "")
        XCTAssertEqual(model.setupStep, .contact)
        XCTAssertEqual(model.lastSpoken, "Please enter a name and a phone number for the emergency contact.")
        model.setupClearContact()
        XCTAssertEqual(model.setupStep, .review)
        XCTAssertNil(model.setupDraft.contact)
    }

    func testClosingSettingsKeepsTheSavedValues() throws {
        let store = InMemorySettingsStore(.configured)
        let model = try makeModel(store)
        model.openSettings()
        model.setupEdit(.units)
        model.setupUnits(.meters)
        model.setupCancel()
        XCTAssertNil(model.setupStep)
        XCTAssertEqual(model.settings.units, .steps)
        XCTAssertEqual(store.saveCount, 0)
    }

    func testNoSettingsScreenOnLaunch() throws {
        let model = try makeModel(InMemorySettingsStore())
        XCTAssertNil(model.setupStep, "There is no setup wizard; Settings opens only from Home")
    }

    /// Data minimization (NFR-10): the contact's name and number never reach the presenter's event log.
    func testContactDetailsNeverReachTheEventLog() throws {
        let model = try makeModel()
        model.openSettings()
        model.setupEdit(.contact)
        model.setupContact(name: "Alex Doe", phone: "555-0199")
        model.setupSave()
        model.openEmergencyHelp()
        model.callForHelp()
        model.simulateFall()
        for _ in 0..<30 { model.advanceFallCountdown() }
        model.beginListening()
        model.handleSpokenText("call Alex Doe at 555-0199")

        XCTAssertTrue(model.log.entries.contains {
            $0.message == "Opening Phone with the saved emergency contact (simulated, no call placed)"
        })
        for entry in model.log.entries {
            XCTAssertFalse(entry.message.contains("Alex Doe"), entry.message)
            XCTAssertFalse(entry.message.contains("555-0199"), entry.message)
            XCTAssertFalse(entry.message.contains("Sam Rivera"), entry.message)
            XCTAssertFalse(entry.message.contains("555-0100"), entry.message)
        }
    }
}
