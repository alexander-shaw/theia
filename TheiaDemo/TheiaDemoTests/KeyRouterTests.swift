import UIKit
import XCTest
@testable import TheiaDemo

@MainActor
final class KeyRouterTests: XCTestCase {
    func testSamePressFromBothSourcesIsDeliveredOnce() {
        let router = KeyRouter()
        var received: [DemoKey] = []
        router.onKey = { received.append($0) }
        router.handle(.walk(.north), from: .gameController, at: 10.00)
        router.handle(.walk(.north), from: .responder, at: 10.02)
        XCTAssertEqual(received, [.walk(.north)])
    }

    func testRepeatedPressesFromOneSourceAllCount() {
        let router = KeyRouter()
        var received: [DemoKey] = []
        router.onKey = { received.append($0) }
        router.handle(.walk(.north), from: .responder, at: 10.00)
        router.handle(.walk(.north), from: .responder, at: 10.05)
        router.handle(.walk(.north), from: .gameController, at: 10.40)
        XCTAssertEqual(received.count, 3)
    }

    func testKeyMapping() {
        XCTAssertEqual(KeyRouter.key(for: UIKeyboardHIDUsage.keyboardW), .walk(.north))
        XCTAssertEqual(KeyRouter.key(for: UIKeyboardHIDUsage.keyboardLeftArrow), .walk(.west))
        XCTAssertEqual(KeyRouter.key(for: UIKeyboardHIDUsage.keyboardF), .fall)
        XCTAssertNil(KeyRouter.key(for: UIKeyboardHIDUsage.keyboardQ))
    }

    func testModelHandlesKeys() throws {
        let model = DemoModel(building: try BuildingLoader.load(named: "building-classic", bundle: Bundle(for: EventLog.self)))
        model.handleKey(.walk(.north))
        XCTAssertEqual(model.simulator.position, GridPoint(x: 7, y: 25))
        model.handleKey(.toggleSignal)
        XCTAssertFalse(model.emitter.signalAvailable)
        model.handleKey(.toggleSignal)
        XCTAssertTrue(model.emitter.signalAvailable)
    }
}
