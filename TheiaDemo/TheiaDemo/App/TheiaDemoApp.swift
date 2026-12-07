import SwiftUI

/// Entry point for the Theia Phase II demonstration prototype.
/// All positioning, beacon, obstacle and emergency behaviour in this app is simulated.
@main
struct TheiaDemoApp: App {
    @StateObject private var model = DemoModel.live()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environmentObject(model.log)
                .onAppear { model.log.record(.system, "Demo started. All location data is simulated.") }
        }
    }
}
