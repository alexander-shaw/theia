import XCTest
@testable import TheiaDemo

final class PositionEstimatorTests: XCTestCase {
    private func makeParts() throws -> (RadioModel, PositionEstimator) {
        let building = try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self))
        return (RadioModel(building: building, profile: .noiseless),
                PositionEstimator(building: building, profile: .noiseless))
    }

    /// A fresh estimator hearing one noiseless scan at the cell.
    private func fix(at p: GridPoint) throws -> (reading: BeaconReading, fix: PositionFix?) {
        let (model, estimator) = try makeParts()
        return estimator.process(model.scan(at: p))
    }

    private func firstID(at p: GridPoint) throws -> String? {
        let result = try fix(at: p)
        guard case .beacons(let ids) = result.reading else { return nil }
        return ids.first
    }

    func testEntranceIsBeaconB01() throws {
        XCTAssertEqual(try firstID(at: GridPoint(x: 7, y: 26)), "B01")
    }

    func testWalkingUpTheHallway() throws {
        let (model, estimator) = try makeParts()
        var firsts: [String?] = []
        for p in [GridPoint(x: 7, y: 26), GridPoint(x: 7, y: 25), GridPoint(x: 7, y: 24), GridPoint(x: 7, y: 23), GridPoint(x: 7, y: 22)] {
            var reading = BeaconReading.none
            for _ in 0..<10 {
                reading = estimator.process(model.scan(at: p)).reading
            }
            if case .beacons(let ids) = reading { firsts.append(ids.first) } else { firsts.append(nil) }
        }
        XCTAssertEqual(firsts[0], "B01")
        XCTAssertEqual(firsts[2], "B02")
        XCTAssertEqual(firsts[4], "B03")
    }

    func testJunctionAndBypassBeacons() throws {
        XCTAssertEqual(try firstID(at: GridPoint(x: 7, y: 14)), "B05")
        XCTAssertEqual(try firstID(at: GridPoint(x: 4, y: 14)), "B08")
        XCTAssertEqual(try firstID(at: GridPoint(x: 9, y: 14)), "B10")
        XCTAssertEqual(try firstID(at: GridPoint(x: 10, y: 12)), "B12")
        XCTAssertEqual(try firstID(at: GridPoint(x: 12, y: 14)), "B11")
    }

    func testBetweenBeaconsReadsNone() throws {
        let result = try fix(at: GridPoint(x: 7, y: 20))
        XCTAssertEqual(result.reading, .none)
        XCTAssertNotNil(result.fix)
    }

    func testFixCellIsCloseToTruth() throws {
        for p in [GridPoint(x: 7, y: 26), GridPoint(x: 7, y: 20), GridPoint(x: 7, y: 14), GridPoint(x: 4, y: 14)] {
            let result = try fix(at: p)
            let found = try XCTUnwrap(result.fix)
            XCTAssertLessThanOrEqual(found.cell.manhattan(to: p), 2, "true cell \(p)")
            XCTAssertGreaterThanOrEqual(found.uncertaintyCells, 0.3)
        }
    }

    func testUnavailableScanner() throws {
        let (_, estimator) = try makeParts()
        let result = estimator.process(nil)
        XCTAssertEqual(result.reading, .unavailable)
        XCTAssertNil(result.fix)
    }

    func testUnknownBeaconsAreIgnoredButReported() throws {
        let (_, estimator) = try makeParts()
        let onlyUnknown = estimator.process(BeaconScan(samples: [BeaconSample(beaconID: "B99", rssi: -60)]))
        XCTAssertEqual(onlyUnknown.reading, .beacons(["B99"]))
        XCTAssertNil(onlyUnknown.fix)

        let mixed = estimator.process(BeaconScan(samples: [
            BeaconSample(beaconID: "B01", rssi: -50),
            BeaconSample(beaconID: "B99", rssi: -55)
        ]))
        XCTAssertEqual(mixed.fix?.unknownIDs, ["B99"])
        XCTAssertEqual(mixed.fix?.nearIDs.first, "B01")
    }

    func testResetClearsTheLastFix() throws {
        let (model, estimator) = try makeParts()
        _ = estimator.process(model.scan(at: GridPoint(x: 7, y: 26)))
        XCTAssertNotNil(estimator.lastFix)
        XCTAssertGreaterThanOrEqual(estimator.lastProcessingMillis, 0)
        estimator.reset()
        XCTAssertNil(estimator.lastFix)
    }
}
