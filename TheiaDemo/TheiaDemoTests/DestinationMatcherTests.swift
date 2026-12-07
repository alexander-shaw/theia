import XCTest
@testable import TheiaDemo

final class DestinationMatcherTests: XCTestCase {
    private func makeMatcher() throws -> DestinationMatcher {
        DestinationMatcher(building: try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self)))
    }

    func testRoomNumberInSentence() throws {
        XCTAssertEqual(try makeMatcher().match("Take me to room 303"), .destination("room303"))
    }

    func testSpokenDigitsMatchAlias() throws {
        XCTAssertEqual(try makeMatcher().match("three oh three please"), .destination("room303"))
    }

    func testAmenityAliases() throws {
        let matcher = try makeMatcher()
        XCTAssertEqual(matcher.match("I need the bathroom"), .destination("restroom"))
        XCTAssertEqual(matcher.match("Coffee shop."), .destination("coffee"))
    }

    func testMeetingRoomMatchesRoom310() throws {
        XCTAssertEqual(try makeMatcher().match("meeting room"), .destination("room310"))
    }

    func testUnknownPhraseAndEmptyAreNoMatch() throws {
        let matcher = try makeMatcher()
        XCTAssertEqual(matcher.match("pizza"), .noMatch)
        XCTAssertEqual(matcher.match(""), .noMatch)
        XCTAssertEqual(matcher.match("  ...  "), .noMatch)
    }

    func testCommands() throws {
        let matcher = try makeMatcher()
        XCTAssertEqual(matcher.match("repeat that"), .command(.repeatLast))
        XCTAssertEqual(matcher.match("cancel"), .command(.stop))
        XCTAssertEqual(matcher.match("this is an emergency"), .command(.emergency))
    }

    func testLongestPhraseWinsAndTiesAreAmbiguous() throws {
        let matcher = try makeMatcher()
        XCTAssertEqual(matcher.match("room 301 not 3"), .destination("room301"))
        XCTAssertEqual(matcher.match("302 or 301"), .ambiguous(["room301", "room302"]))
    }
}
