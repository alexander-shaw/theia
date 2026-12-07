import SwiftUI

/// Entry point for the Theia Phase II demonstration prototype.
/// All positioning, beacon, obstacle and emergency behaviour in this app is simulated.
@main
struct TheiaDemoApp: App {
    /// Held in @State rather than @StateObject so the app body does not re-run on every model change;
    /// views that need updates observe the model themselves.
    @State private var model = DemoModel.live()

    var body: some Scene {
        WindowGroup {
            RootView(model: model)
                .environmentObject(model)
                .environmentObject(model.log)
                .onAppear { model.log.record(.system, "Demo started. All location data is simulated.") }
        }
    }
}
