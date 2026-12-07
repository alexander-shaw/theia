import XCTest
@testable import TheiaDemo

final class LocationEstimatorTests: XCTestCase {
    private func makeEstimator() throws -> LocationEstimator {
        LocationEstimator(building: try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self)))
    }

    func testFirstKnownBeaconMovesToEntrance() throws {
        let estimator = try makeEstimator()
        XCTAssertEqual(estimator.status, .unknown)
        guard case .moved(let estimate) = estimator.process(.beacons(["B01"])) else {
            return XCTFail("expected moved")
        }
        XCTAssertEqual(estimate.description, "Main Entrance")
        XCTAssertEqual(estimate.beaconID, "B01")
        XCTAssertEqual(estimator.status, .located)
        XCTAssertTrue(estimator.hasValidLocation)
    }

    func testRepeatedBeaconIsUnchangedAndDifferentBeaconMoves() throws {
        let estimator = try makeEstimator()
        _ = estimator.process(.beacons(["B01"]))
        XCTAssertEqual(estimator.process(.beacons(["B01", "B02"])), .unchanged)
        guard case .moved(let estimate) = estimator.process(.beacons(["B02"])) else {
            return XCTFail("expected moved")
        }
        XCTAssertEqual(estimate.description, "Restroom")
    }

    func testNoBeaconAfterLocatedReportsBetweenBeaconsOnce() throws {
        let estimator = try makeEstimator()
        _ = estimator.process(.beacons(["B03"]))
        XCTAssertEqual(estimator.process(.none), .betweenBeacons)
        XCTAssertEqual(estimator.status, .betweenBeacons)
        XCTAssertEqual(estimator.process(.none), .unchanged)
        XCTAssertEqual(estimator.estimate?.beaconID, "B03")
        XCTAssertTrue(estimator.hasValidLocation)
        // Seeing the same beacon again does not re-announce.
        XCTAssertEqual(estimator.process(.beacons(["B03"])), .unchanged)
        XCTAssertEqual(estimator.status, .located)
    }

    func testNoBeaconBeforeAnyLocationIsUnchanged() throws {
        let estimator = try makeEstimator()
        XCTAssertEqual(estimator.process(.none), .unchanged)
        XCTAssertEqual(estimator.status, .unknown)
        XCTAssertFalse(estimator.hasValidLocation)
    }

    func testUnknownBeaconIsIgnored() throws {
        let estimator = try makeEstimator()
        _ = estimator.process(.beacons(["B01"]))
        let before = estimator.estimate
        XCTAssertEqual(estimator.process(.beacons(["B99"])), .unrecognized("B99"))
        XCTAssertEqual(estimator.status, .unrecognized("B99"))
        XCTAssertEqual(estimator.estimate, before)
        XCTAssertEqual(estimator.process(.beacons(["B01"])), .unchanged)
        XCTAssertEqual(estimator.status, .located)
    }

    func testSignalLossAndRecovery() throws {
        let estimator = try makeEstimator()
        _ = estimator.process(.beacons(["B01"]))
        XCTAssertEqual(estimator.process(.unavailable), .signalLost)
        XCTAssertEqual(estimator.status, .lost)
        XCTAssertFalse(estimator.hasValidLocation)
        XCTAssertEqual(estimator.process(.unavailable), .unchanged)
        guard case .moved(let estimate) = estimator.process(.beacons(["B05"])) else {
            return XCTFail("expected moved")
        }
        XCTAssertEqual(estimate.description, "Hallway Junction")
        XCTAssertEqual(estimator.status, .located)
    }

    func testSignalRestoredAtSameBeacon() throws {
        let estimator = try makeEstimator()
        _ = estimator.process(.beacons(["B01"]))
        _ = estimator.process(.unavailable)
        XCTAssertEqual(estimator.process(.beacons(["B01"])), .signalRestored)
        XCTAssertEqual(estimator.status, .located)
    }

    func testSignalRestoredBetweenBeacons() throws {
        let estimator = try makeEstimator()
        _ = estimator.process(.beacons(["B01"]))
        _ = estimator.process(.unavailable)
        XCTAssertEqual(estimator.process(.none), .signalRestored)
        XCTAssertEqual(estimator.status, .betweenBeacons)
    }

    func testHallwayBeaconDescription() throws {
        let estimator = try makeEstimator()
        guard case .moved(let estimate) = estimator.process(.beacons(["B04"])) else {
            return XCTFail("expected moved")
        }
        XCTAssertEqual(estimate.description, "Hallway near beacon B04")
        XCTAssertNil(estimate.locationID)
    }
}
