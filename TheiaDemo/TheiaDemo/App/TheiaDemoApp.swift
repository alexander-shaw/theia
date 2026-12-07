import SwiftUI

/// Entry point for the Theia Phase II demonstration prototype.
/// All positioning, beacon, obstacle and emergency behaviour in this app is simulated.
@main
struct TheiaDemoApp: App {
    @StateObject private var eventLog = EventLog()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(eventLog)
                .onAppear { eventLog.record(.system, "Demo started. All location data is simulated.") }
        }
    }
}
