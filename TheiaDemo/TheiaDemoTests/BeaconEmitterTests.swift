import XCTest
@testable import TheiaDemo

@MainActor
final class BeaconEmitterTests: XCTestCase {
    private func makeEmitter() throws -> BeaconEmitter {
        BeaconEmitter(building: try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self)))
    }

    func testReadingsFollowBeaconRange() throws {
        let emitter = try makeEmitter()
        XCTAssertEqual(emitter.read(at: GridPoint(x: 7, y: 25)), .beacons(["B01", "B02"]))
        XCTAssertEqual(emitter.lastReading, .beacons(["B01", "B02"]))
        XCTAssertEqual(emitter.read(at: GridPoint(x: 7, y: 20)), .none)
        XCTAssertEqual(emitter.lastReading, .none)
    }

    func testSignalLossGivesUnavailable() throws {
        let emitter = try makeEmitter()
        emitter.signalAvailable = false
        XCTAssertEqual(emitter.read(at: GridPoint(x: 7, y: 26)), .unavailable)
    }

    func testUnknownBeaconReading() throws {
        let emitter = try makeEmitter()
        XCTAssertEqual(emitter.unknownBeaconReading(), .beacons(["B99"]))
        XCTAssertEqual(emitter.lastReading, .beacons(["B99"]))
    }
}
