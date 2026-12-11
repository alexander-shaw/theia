import Foundation

/// The fall alert countdown (FR-13, FR-14). The model calls `tick()` once per second; the engine
/// itself owns no timer, so it is deterministic and unit-testable.
final class FallAlert {
    enum State: Equatable {
        case idle
        case counting(remaining: Int)
        case cancelled
        case escalated(reason: String)
    }

    /// Seconds the person has to respond before help is called.
    static let duration = 30
    private static let warningSeconds = 10

    private(set) var state: State = .idle

    /// Theia only opens the Phone app; it never places or connects a call (WRS 2.2.8).
    static let handoffText = "Opening the phone. You complete the call."

    private var isCounting: Bool {
        if case .counting = state { return true }
        return false
    }

    func trigger() -> [NavigationSession.Output] {
        if isCounting { return [] }
        state = .counting(remaining: Self.duration)
        return [
            .log("Fall detected (simulated)"),
            .speak("Fall detected. Are you okay? I will open the phone in \(Self.duration) seconds unless you say I'm okay."),
        ]
    }

    /// One second has passed.
    func tick() -> [NavigationSession.Output] {
        guard case .counting(let remaining) = state else { return [] }
        let next = remaining - 1
        if next <= 0 {
            return escalate("No response in \(Self.duration) seconds")
        }
        state = .counting(remaining: next)
        if next == Self.warningSeconds {
            return [.speak("Opening the phone in \(Self.warningSeconds) seconds.")]
        }
        return []
    }

    func imOkay() -> [NavigationSession.Output] {
        guard isCounting else { return [] }
        state = .cancelled
        return [.log("Fall alert cancelled by user"), .speak("Glad you are okay. Alert cancelled.")]
    }

    func callNow() -> [NavigationSession.Output] {
        guard isCounting else { return [] }
        return escalate("Call for help pressed")
    }

    func reset() {
        state = .idle
    }

    private func escalate(_ reason: String) -> [NavigationSession.Output] {
        state = .escalated(reason: reason)
        return [.log("Emergency handoff: \(reason)"), .speak(Self.handoffText)]
    }
}
