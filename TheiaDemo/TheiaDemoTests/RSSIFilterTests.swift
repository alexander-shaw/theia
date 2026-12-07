import XCTest
@testable import TheiaDemo

final class RSSIFilterTests: XCTestCase {
    private func variance(_ values: [Double]) -> Double {
        let mean = values.reduce(0, +) / Double(values.count)
        return values.map { ($0 - mean) * ($0 - mean) }.reduce(0, +) / Double(values.count)
    }

    func testNoiselessConstantInputIsReturnedExactly() {
        let filter = RSSIFilter(profile: .noiseless)
        let scan = BeaconScan(samples: [BeaconSample(beaconID: "B01", rssi: -67.25)])
        for _ in 0..<10 {
            let result = filter.update(scan)
            XCTAssertEqual(result.count, 1)
            XCTAssertEqual(result[0].rssi, -67.25)
            XCTAssertEqual(result[0].rawRSSI, -67.25)
        }
    }

    func testFilteringReducesVariance() {
        let filter = RSSIFilter(profile: .standard)
        var rng = SeededGenerator(seed: 7)
        var raw: [Double] = []
        var filtered: [Double] = []
        for _ in 0..<50 {
            let z = -70.0 + 2.0 * rng.nextGaussian()
            let result = filter.update(BeaconScan(samples: [BeaconSample(beaconID: "B01", rssi: z)]))
            raw.append(z)
            filtered.append(result[0].rssi)
        }
        XCTAssertLessThan(variance(Array(filtered.suffix(30))), variance(Array(raw.suffix(30))))
    }

    func testBeaconMissingTooLongIsDropped() {
        let filter = RSSIFilter(profile: .standard)
        let a = BeaconSample(beaconID: "A", rssi: -60)
        let onlyA = BeaconScan(samples: [a])
        _ = filter.update(BeaconScan(samples: [a, BeaconSample(beaconID: "B", rssi: -60)]))

        // Missing for 3 scans: still remembered, so the filter blends the new value.
        for _ in 0..<3 {
            XCTAssertEqual(filter.update(onlyA).map { $0.beaconID }, ["A"])
        }
        let kept = filter.update(BeaconScan(samples: [a, BeaconSample(beaconID: "B", rssi: -64)]))
        let keptB = kept.first { $0.beaconID == "B" }
        XCTAssertNotNil(keptB)
        XCTAssertNotEqual(keptB?.rssi, -64)

        // Missing for 4 scans: forgotten, so it starts fresh.
        for _ in 0..<4 {
            XCTAssertEqual(filter.update(onlyA).map { $0.beaconID }, ["A"])
        }
        let fresh = filter.update(BeaconScan(samples: [a, BeaconSample(beaconID: "B", rssi: -64)]))
        XCTAssertEqual(fresh.first { $0.beaconID == "B" }?.rssi, -64)
    }

    func testResultIsSortedByFilteredStrength() {
        let filter = RSSIFilter(profile: .noiseless)
        let result = filter.update(BeaconScan(samples: [
            BeaconSample(beaconID: "B", rssi: -80),
            BeaconSample(beaconID: "A", rssi: -60)
        ]))
        XCTAssertEqual(result.map { $0.beaconID }, ["A", "B"])
        XCTAssertLessThan(result[0].distanceCells, result[1].distanceCells)
    }

    func testLargeJumpIsFollowedImmediately() {
        let filter = RSSIFilter(profile: .standard)
        _ = filter.update(BeaconScan(samples: [BeaconSample(beaconID: "A", rssi: -60)]))
        let result = filter.update(BeaconScan(samples: [BeaconSample(beaconID: "A", rssi: -85)]))
        XCTAssertEqual(result[0].rssi, -85)
    }
}
