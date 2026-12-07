import XCTest
@testable import TheiaDemo

final class BuildingTests: XCTestCase {
    private func bundled() throws -> Building {
        try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self))
    }

    func testBundledBuildingLoadsAndValidates() throws {
        let building = try bundled()
        XCTAssertEqual(building.width, 15)
        XCTAssertEqual(building.height, 28)
        XCTAssertEqual(building.validate(), [])
    }

    func testDestinations() throws {
        let names = try bundled().destinations.map(\.name)
        XCTAssertEqual(names.count, 7)
        XCTAssertTrue(names.contains("Room 302"))
        XCTAssertTrue(names.contains("Meeting Room 310"))
        XCTAssertEqual(names, names.sorted())
    }

    func testNeighborsAndLengths() throws {
        let building = try bundled()
        XCTAssertEqual(Set(building.neighbors(of: "cross")), ["coffee", "room302", "room303", "pillar_w"])
        XCTAssertEqual(building.length(from: "cross", to: "room303"), 6)
        XCTAssertEqual(building.length(from: "room303", to: "cross"), 6)
        XCTAssertNil(building.length(from: "entrance", to: "room310"))
    }

    func testPillarBlocksButBypassIsWalkable() throws {
        let building = try bundled()
        XCTAssertFalse(building.isWalkable(GridPoint(x: 10, y: 14)))
        XCTAssertTrue(building.isWalkable(GridPoint(x: 9, y: 14)))
        XCTAssertTrue(building.isWalkable(GridPoint(x: 10, y: 12)))
        XCTAssertFalse(building.isWalkable(GridPoint(x: -1, y: 14)))
        XCTAssertFalse(building.isWalkable(GridPoint(x: 0, y: 0)))
    }

    func testBeaconsInRangeAreOrderedByDistanceThenID() throws {
        let building = try bundled()
        XCTAssertEqual(building.beacons(inRangeOf: GridPoint(x: 7, y: 25)).map(\.id), ["B01", "B02"])
        XCTAssertEqual(building.beacons(inRangeOf: GridPoint(x: 7, y: 26)).map(\.id), ["B01"])
        XCTAssertTrue(building.beacons(inRangeOf: GridPoint(x: 7, y: 20)).isEmpty)
    }

    func testCells() throws {
        let building = try bundled()
        let up = building.cells(from: GridPoint(x: 7, y: 14), to: GridPoint(x: 7, y: 10))
        XCTAssertEqual(up.count, 5)
        XCTAssertEqual(up.first, GridPoint(x: 7, y: 14))
        XCTAssertEqual(up.last, GridPoint(x: 7, y: 10))
        XCTAssertTrue(building.cells(from: GridPoint(x: 0, y: 0), to: GridPoint(x: 2, y: 2)).isEmpty)
    }

    func testGridHelpers() {
        let p = GridPoint(x: 2, y: 3)
        XCTAssertEqual(p.manhattan(to: GridPoint(x: 5, y: 1)), 5)
        XCTAssertEqual(p + GridPoint(x: 1, y: -1), GridPoint(x: 3, y: 2))
        XCTAssertEqual(Set(p.neighbors4).count, 4)
        let rect = GridRect(x: 1, y: 1, width: 2, height: 2)
        XCTAssertEqual(rect.points.count, 4)
        XCTAssertTrue(rect.contains(GridPoint(x: 2, y: 2)))
        XCTAssertFalse(rect.contains(GridPoint(x: 3, y: 1)))
    }

    func testValidateReportsProblems() {
        let broken = Building(
            name: "Broken",
            width: 5,
            height: 5,
            areas: [Area(id: "hall", kind: .hallway, rect: GridRect(x: 0, y: 0, width: 5, height: 1))],
            locations: [
                Location(id: "a", name: "A", kind: .room, point: GridPoint(x: 0, y: 0), isDestination: true, aliases: []),
                Location(id: "b", name: "B", kind: .room, point: GridPoint(x: 4, y: 0), isDestination: true, aliases: [])
            ],
            connections: [Connection(from: "a", to: "missing")],
            beacons: [Beacon(id: "B1", point: GridPoint(x: 9, y: 9), radius: 1, locationID: nil)],
            obstacles: []
        )
        let problems = broken.validate()
        XCTAssertTrue(problems.contains { $0.contains("missing") })
        XCTAssertTrue(problems.contains { $0.contains("Beacon B1") })
        XCTAssertTrue(problems.contains { $0.contains("not connected") })
    }

    func testDecodeMinimalJSON() throws {
        let json = """
        {"name":"Mini","width":2,"height":1,
         "areas":[{"id":"h","kind":"hallway","rect":{"x":0,"y":0,"width":2,"height":1}}],
         "locations":[{"id":"a","name":"A","kind":"room","point":{"x":0,"y":0},"isDestination":true,"aliases":[]}],
         "connections":[],
         "beacons":[{"id":"B1","point":{"x":1,"y":0},"radius":1}],
         "obstacles":[]}
        """
        let building = try BuildingLoader.decode(Data(json.utf8))
        XCTAssertEqual(building.name, "Mini")
        XCTAssertNil(building.beacons.first?.locationID)
        XCTAssertEqual(building.validate(), [])
    }

    func testMissingResourceThrows() {
        XCTAssertThrowsError(try BuildingLoader.load(named: "nope", bundle: Bundle(for: EventLog.self)))
    }
}
