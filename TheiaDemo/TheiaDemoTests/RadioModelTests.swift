import XCTest
@testable import TheiaDemo

final class RadioModelTests: XCTestCase {
    private func makeModel(_ profile: RadioProfile = .noiseless) throws -> RadioModel {
        RadioModel(building: try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self)), profile: profile)
    }

    private func beacon(_ id: String, in model: RadioModel) throws -> Beacon {
        try XCTUnwrap(model.building.beacons.first { $0.id == id })
    }

    func testProfileConversionsAreInverses() {
        let profile = RadioProfile.standard
        for meters in [0.5, 1.0, 1.5, 3.0, 12.0] {
            XCTAssertEqual(profile.meters(forRSSI: profile.rssi(atMeters: meters)), meters, accuracy: 1e-9)
        }
        XCTAssertEqual(profile.rssi(atMeters: 1.0), profile.txPowerAt1m, accuracy: 1e-12)
    }

    func testSignalIsStrongestAtTheBeaconItself() throws {
        let model = try makeModel()
        let b01 = try beacon("B01", in: model)
        let atBeacon = model.expectedRSSI(of: b01, at: GridPoint(x: 7, y: 26))
        let oneAway = model.expectedRSSI(of: b01, at: GridPoint(x: 7, y: 25))
        XCTAssertGreaterThan(atBeacon, oneAway)
    }

    func testSignalFallsWithDistanceAlongHallway() throws {
        let model = try makeModel()
        let b01 = try beacon("B01", in: model)
        let near = model.expectedRSSI(of: b01, at: GridPoint(x: 7, y: 25))
        let far = model.expectedRSSI(of: b01, at: GridPoint(x: 7, y: 22))
        XCTAssertGreaterThan(near, far)
    }

    func testWallCells() throws {
        let model = try makeModel()
        XCTAssertGreaterThan(model.wallCells(from: GridPoint(x: 7, y: 4), to: GridPoint(x: 1, y: 8)), 0)
        XCTAssertEqual(model.wallCells(from: GridPoint(x: 7, y: 26), to: GridPoint(x: 7, y: 20)), 0)
    }

    func testWallsWeakenTheSignal() throws {
        let model = try makeModel()
        let b07 = try beacon("B07", in: model)
        let target = GridPoint(x: 1, y: 8)
        let walls = model.wallCells(from: b07.point, to: target)
        XCTAssertGreaterThan(walls, 0)
        let dx = Double(b07.point.x - target.x)
        let dy = Double(b07.point.y - target.y)
        let meters = (dx * dx + dy * dy).squareRoot() * model.profile.metersPerCell
        XCTAssertLessThan(model.expectedRSSI(of: b07, at: target), model.profile.rssi(atMeters: meters))
    }

    func testSeededNoisyScansRepeatAndDiffer() throws {
        let model = try makeModel(.standard)
        let p = GridPoint(x: 7, y: 20)
        var a = SeededGenerator(seed: 42)
        var b = SeededGenerator(seed: 42)
        var c = SeededGenerator(seed: 43)
        let first = model.scan(at: p, using: &a)
        let second = model.scan(at: p, using: &b)
        let third = model.scan(at: p, using: &c)
        XCTAssertEqual(first, second)
        XCTAssertNotEqual(first, third)
    }

    func testNoiselessScanIsSortedStrongestFirst() throws {
        let model = try makeModel()
        let scan = model.scan(at: GridPoint(x: 7, y: 26))
        XCTAssertEqual(scan.samples.first?.beaconID, "B01")
        let values = scan.samples.map { $0.rssi }
        XCTAssertEqual(values, values.sorted(by: >))
        var rng = SeededGenerator(seed: 1)
        XCTAssertEqual(model.scan(at: GridPoint(x: 7, y: 26), using: &rng), scan)
    }
}
