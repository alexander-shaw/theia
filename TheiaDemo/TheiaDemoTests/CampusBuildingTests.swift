import XCTest
@testable import TheiaDemo

/// The demo floor: rooms with doors off a main corridor, so routes leave a room, turn through the
/// corridors and enter the destination room.
@MainActor
final class CampusBuildingTests: XCTestCase {
    private func building() throws -> Building {
        try BuildingLoader.load(bundle: Bundle(for: EventLog.self))
    }

    private func liveModel(_ speaker: RecordingSpeaker = RecordingSpeaker()) throws -> DemoModel {
        DemoModel(building: try building(), speaker: speaker, radioProfile: .noiseless)
    }

    private func instructions(from start: String, to destination: String) throws -> [String] {
        let b = try building()
        guard case .route(let route) = RoutePlanner(building: b).plan(from: try XCTUnwrap(b.location(start)).point, to: destination) else {
            XCTFail("no route from \(start) to \(destination)")
            return []
        }
        return InstructionGenerator(building: b).instructions(for: route).map(\.text)
    }

    private func followRoute(_ model: DemoModel, limit: Int = 120) {
        model.simulator.setAutoPath(model.navRouteCells)
        for _ in 0..<limit {
            if case .arrived = model.navState { return }
            if !model.simulator.stepAlongPath() { return }
        }
    }

    func testBuildingIsValidAndHasManyRooms() throws {
        let b = try building()
        XCTAssertEqual(b.validate(), [])
        XCTAssertGreaterThanOrEqual(b.destinations.count, 11)
        XCTAssertGreaterThanOrEqual(b.areas.filter { $0.kind == .door }.count, 8)
    }

    func testClassroomRouteLeavesAndEntersRoomsThroughDoors() throws {
        XCTAssertEqual(try instructions(from: "restroom", to: "room303"), [
            "Walk 5 steps through the door. Then turn left.",
            "Walk 6 steps. Then turn left.",
            "Walk 5 steps through the door. You will arrive at Room 303.",
        ])
    }

    func testLeavingARoomTurnsTheRightWay() throws {
        XCTAssertEqual(try instructions(from: "room302", to: "elevators"), [
            "Walk 5 steps through the door. Then turn right.",
            "Walk 9 steps. You will arrive at Elevators.",
        ])
    }

    func testCoffeeShopDoorIsOnTheSide() throws {
        XCTAssertEqual(try instructions(from: "entrance", to: "coffee"), [
            "Walk 7 steps. Then turn right.",
            "Walk 4 steps through the door. You will arrive at Coffee Shop.",
        ])
    }

    func testScenario1InTheLiveApp() throws {
        let speaker = RecordingSpeaker()
        let model = try liveModel(speaker)
        model.simulator.reset(to: "restroom")
        model.startNavigation(to: "room303")
        XCTAssertEqual(model.lastSpoken, "Walk 5 steps through the door. Then turn left.")
        followRoute(model)
        XCTAssertEqual(model.navState, .arrived(destinationID: "room303"), "spoken: \(speaker.spoken)")
        XCTAssertTrue(speaker.spoken.contains { $0.hasPrefix("Turn left now.") }, "spoken: \(speaker.spoken)")
    }

    func testScenario3PillarInTheLiveApp() throws {
        let speaker = RecordingSpeaker()
        let model = try liveModel(speaker)
        model.startNavigation(to: "room310")
        followRoute(model)
        XCTAssertTrue(
            speaker.spoken.contains("Pillar ahead. Take 2 steps to the left. Then turn right."),
            "spoken: \(speaker.spoken)"
        )
        XCTAssertEqual(model.navState, .arrived(destinationID: "room310"), "spoken: \(speaker.spoken)")
    }

    func testScenario3PillarInSimpleMode() throws {
        let model = DemoModel(building: try building())
        model.startNavigation(to: "room310")
        followRoute(model)
        XCTAssertTrue(model.log.entries.contains { $0.message == "Theia says: Pillar ahead. Take 2 steps to the left. Then turn right." })
        XCTAssertEqual(model.navState, .arrived(destinationID: "room310"))
    }

    func testEveryDestinationIsReachableFromTheEntranceInTheLiveApp() throws {
        for destination in try building().destinations where destination.id != "entrance" {
            let model = try liveModel()
            model.startNavigation(to: destination.id)
            followRoute(model)
            XCTAssertEqual(model.navState, .arrived(destinationID: destination.id), destination.name)
        }
    }
}
