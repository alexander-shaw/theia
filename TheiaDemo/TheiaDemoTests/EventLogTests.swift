import XCTest
@testable import TheiaDemo

final class EventLogTests: XCTestCase {
    func testRecordsEntriesInOrderWithIncreasingIDs() {
        let log = EventLog()
        log.record(.beacon, "B1 seen")
        log.record(.location, "Now near Room 301")

        XCTAssertEqual(log.entries.map(\.message), ["B1 seen", "Now near Room 301"])
        XCTAssertEqual(log.entries.map(\.kind), [.beacon, .location])
        XCTAssertLessThan(log.entries[0].id, log.entries[1].id)
    }

    func testDropsOldestEntriesPastCapacity() {
        let log = EventLog(capacity: 3)
        for i in 1...5 { log.record(.system, "e\(i)") }

        XCTAssertEqual(log.entries.map(\.message), ["e3", "e4", "e5"])
    }

    func testFiltersByKindAndClears() {
        let log = EventLog()
        log.record(.beacon, "a")
        log.record(.navigation, "b")
        log.record(.beacon, "c")

        XCTAssertEqual(log.entries(of: .beacon).map(\.message), ["a", "c"])
        log.clear()
        XCTAssertTrue(log.entries.isEmpty)
    }

    func testUsesInjectedClock() {
        let fixed = Date(timeIntervalSince1970: 1_000)
        let log = EventLog(clock: { fixed })
        log.record(.user, "tap")
        XCTAssertEqual(log.entries.first?.time, fixed)
    }
}
