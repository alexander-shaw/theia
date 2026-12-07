import XCTest
@testable import TheiaDemo

@MainActor
final class DemoModelTests: XCTestCase {
    private func makeModel() throws -> DemoModel {
        DemoModel(building: try BuildingLoader.load(bundle: Bundle(for: EventLog.self)))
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
}
