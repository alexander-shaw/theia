import XCTest
@testable import TheiaDemo

final class TrilaterationTests: XCTestCase {
    func testExactDistancesRecoverThePoint() throws {
        let anchors: [(point: PlanePoint, distance: Double)] = [
            (point: PlanePoint(x: 0, y: 0), distance: 5.0),
            (point: PlanePoint(x: 10, y: 0), distance: 65.0.squareRoot()),
            (point: PlanePoint(x: 0, y: 10), distance: 45.0.squareRoot())
        ]
        let result = try XCTUnwrap(Trilateration.solve(anchors))
        XCTAssertEqual(result.point.x, 3, accuracy: 0.05)
        XCTAssertEqual(result.point.y, 4, accuracy: 0.05)
        XCTAssertLessThan(result.rmsError, 0.05)
    }

    func testSingleAnchorReturnsThatAnchor() throws {
        let anchors: [(point: PlanePoint, distance: Double)] = [(point: PlanePoint(x: 7, y: 26), distance: 1.0)]
        let result = try XCTUnwrap(Trilateration.solve(anchors))
        XCTAssertEqual(result.point, PlanePoint(x: 7, y: 26))
        XCTAssertEqual(result.rmsError, 1.0, accuracy: 1e-9)
    }

    func testEmptyReturnsNil() {
        let anchors: [(point: PlanePoint, distance: Double)] = []
        XCTAssertNil(Trilateration.solve(anchors))
    }
}
