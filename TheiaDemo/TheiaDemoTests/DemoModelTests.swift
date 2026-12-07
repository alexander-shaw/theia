import XCTest
@testable import TheiaDemo

@MainActor
final class DemoModelTests: XCTestCase {
    func testModelExposesBuildingAndFreshLog() throws {
        let building = try BuildingLoader.load(bundle: Bundle(for: EventLog.self))
        let model = DemoModel(building: building)
        XCTAssertEqual(model.building.destinations.count, 7)
        XCTAssertTrue(model.log.entries.isEmpty)
    }
}
