import XCTest
@testable import TheiaDemo

/// The demo running on simulated radio scans and Theia's positioning pipeline, as the live app does.
@MainActor
final class LiveSignalTests: XCTestCase {
    private func makeModel(_ profile: RadioProfile = .noiseless) throws -> DemoModel {
        DemoModel(
            building: try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self)),
            radioProfile: profile
        )
    }

    func testStartupLocationComesFromTheRadioPipeline() throws {
        let model = try makeModel()
        XCTAssertTrue(model.usesRadio)
        XCTAssertEqual(model.theiaEstimate?.description, "Main Entrance")
        XCTAssertEqual(model.theiaStatus, .located)
        let fix = try XCTUnwrap(model.monitor.fix)
        XCTAssertEqual(fix.nearIDs.first, "B01")
        XCTAssertLessThan(try XCTUnwrap(model.monitor.errorMeters), 1.5)
        XCTAssertEqual(model.monitor.scanCount, 1)
        XCTAssertEqual(model.monitor.stream.count, 1)
    }

    func testWalkingUpdatesTheEstimate() throws {
        let model = try makeModel()
        model.simulator.move(.north)
        model.simulator.move(.north)
        XCTAssertEqual(model.theiaEstimate?.description, "Restroom")
        XCTAssertEqual(model.monitor.truth, GridPoint(x: 7, y: 24))
    }

    func testWalkingTheRouteReachesArrival() throws {
        let model = try makeModel()
        model.startNavigation(to: "room303")
        XCTAssertEqual(model.navState, .navigating(destinationID: "room303"))
        model.simulator.setAutoPath(model.navRouteCells)
        var steps = 0
        while model.simulator.stepAlongPath() && steps < 200 { steps += 1 }
        XCTAssertEqual(model.navState, .arrived(destinationID: "room303"))
        XCTAssertEqual(model.lastSpoken, "You have arrived at Room 303.")
    }

    func testNoisyScansDoNotMoveTheEstimateOrFloodTheLog() throws {
        let model = try makeModel(.standard)
        for _ in 0..<50 { model.scanNow() }
        XCTAssertEqual(model.theiaEstimate?.description, "Main Entrance")
        XCTAssertEqual(model.monitor.scanCount, 51)
        XCTAssertNotNil(model.monitor.errorMeters)
        XCTAssertLessThanOrEqual(model.log.entries(of: .beacon).count, 3)
    }

    func testSignalLossAndRestore() throws {
        let model = try makeModel()
        model.setSignal(available: false)
        XCTAssertEqual(model.theiaStatus, .lost)
        XCTAssertNil(model.monitor.fix)
        XCTAssertFalse(model.monitor.signalAvailable)
        XCTAssertEqual(model.monitor.stream.last?.quality, .lost)
        model.setSignal(available: true)
        XCTAssertNotNil(model.monitor.fix)
        XCTAssertNotEqual(model.theiaStatus, .lost)
    }

    func testInjectedUnknownBeaconIsReportedAndIgnored() throws {
        let model = try makeModel()
        model.injectUnknownBeacon()
        XCTAssertEqual(model.monitor.fix?.unknownIDs, ["B99"])
        XCTAssertTrue(model.log.entries.contains { $0.message.contains("Unknown beacon B99 ignored") })
        XCTAssertEqual(model.theiaEstimate?.description, "Main Entrance")
    }

    func testRadioNoiseControl() throws {
        let model = try makeModel(.standard)
        XCTAssertEqual(model.radioNoise, 2)
        model.setRadioNoise(4)
        XCTAssertEqual(model.radioNoise, 4)
        XCTAssertEqual(model.radio?.profile.noiseSigma, 4)
    }

    func testSimpleModeHasNoRadio() throws {
        let model = DemoModel(building: try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self)))
        XCTAssertFalse(model.usesRadio)
        XCTAssertEqual(model.monitor.scanCount, 0)
    }

    func testMonitorStreamIsBoundedAndRateCountsRecentFixes() {
        let monitor = SignalMonitor(metersPerCell: 0.75)
        let fix = PositionFix(
            point: PlanePoint(x: 3, y: 4),
            cell: GridPoint(x: 3, y: 4),
            uncertaintyCells: 0.5,
            beacons: [],
            nearIDs: [],
            unknownIDs: []
        )
        for i in 0..<100 {
            monitor.record(
                fix: fix,
                truth: GridPoint(x: 0, y: 0),
                millis: 0.1,
                heard: 4,
                signalAvailable: true,
                uptime: Double(i) * 0.2
            )
        }
        XCTAssertEqual(monitor.stream.count, SignalMonitor.streamCapacity)
        XCTAssertEqual(monitor.scanCount, 100)
        XCTAssertEqual(try XCTUnwrap(monitor.errorMeters), 3.75, accuracy: 0.001)
        XCTAssertEqual(monitor.fixesPerSecond, 5.5, accuracy: 0.6)
        XCTAssertEqual(monitor.stream.last?.quality, .poor)
    }
}
