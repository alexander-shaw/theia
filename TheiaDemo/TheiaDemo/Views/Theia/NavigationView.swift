import SwiftUI

/// Navigation screen (WRS 4.1.4): the current direction, read aloud.
struct TheiaNavigationView: View {
    @EnvironmentObject private var model: DemoModel
    @StateObject private var listener = SpeechListener()
    @State private var listening = false

    private var subtitle: String {
        let near = model.theiaEstimate?.description ?? "unknown"
        return "To \(model.navDestinationName) · Near \(near)"
    }

    var body: some View {
        TheiaScreen(
            title: "Navigation",
            subtitle: subtitle,
            cardLabel: "Next direction",
            headline: model.navInstruction ?? "",
            detail: "Directions are read aloud.",
            cardContent: AnyView(cardContent),
            actions: [
                TheiaAction(title: listening ? "Done speaking" : "Voice command") { toggleListening() },
                TheiaAction(title: "Stop navigation") {
                    stopListening()
                    model.stopNavigation()
                },
            ],
            audio: listening
                ? .listening(hint: "Say where am I, repeat, stop, or emergency.")
                : .speaking(hint: "Press Voice command and say where am I, repeat, stop, or emergency."),
            onRepeat: { model.repeatInstruction() },
            onEmergency: { model.openEmergencyHelp() }
        )
        .onDisappear { stopListening() }
    }

    @ViewBuilder
    private var cardContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let progress = model.navProgress {
                TurnProgressView(progress: progress, units: model.settings.units)
            }
            if listening {
                VoiceCommandPanel(listener: listener) { phrase in finish(with: phrase) }
            }
        }
    }

    private func toggleListening() {
        if listening {
            finish(with: listener.stop())
            return
        }
        model.log.record(.user, "Voice command pressed")
        model.speaker.stopSpeaking()
        listener.hints = ["where am I", "repeat", "stop", "emergency"] + model.building.destinations.map(\.name)
        listener.onFinished = { text in
            listening = false
            model.handleNavigationVoice(text)
        }
        listener.start()
        listening = true
    }

    private func finish(with text: String) {
        if listener.isListening { _ = listener.stop() }
        listening = false
        model.handleNavigationVoice(text)
        NotificationCenter.default.post(name: .theiaRefocusKeyboard, object: nil)
    }

    private func stopListening() {
        guard listening else { return }
        _ = listener.stop()
        listening = false
    }
}

/// Transcript while listening for a navigation voice command, with simulated voice buttons as a fallback.
struct VoiceCommandPanel: View {
    @ObservedObject var listener: SpeechListener
    let onPhrase: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(listener.transcript.isEmpty ? "Listening..." : listener.transcript, systemImage: "mic.fill")
                .font(.title3.weight(.semibold))
            if let problem = listener.problem {
                Text(problem).font(.callout)
            }
            Text("Simulated voice").font(.subheadline.weight(.semibold))
            HStack(spacing: 8) {
                ForEach(["where am I", "repeat", "stop"], id: \.self) { phrase in
                    Button("Say \"\(phrase)\"") { onPhrase(phrase) }
                        .buttonStyle(TheiaButtonStyle())
                }
            }
        }
    }
}

/// Live turn-by-turn panel: a large arrow, the steps left to the turn, and progress along the route.
/// Shape and text carry the meaning, not color (NFR-02).
struct TurnProgressView: View {
    let progress: NavigationSession.Progress
    var units: DistanceUnit = .steps

    private var symbol: String {
        if progress.offRouteSteps >= NavigationSession.offRouteSteps { return "arrow.triangle.2.circlepath" }
        switch progress.turn {
        case .left: return "arrow.turn.up.left"
        case .right: return "arrow.turn.up.right"
        case .straight: return "arrow.up"
        case .arrive: return "mappin.and.ellipse"
        case .floorChange: return "arrow.up.arrow.down.square"
        }
    }

    private var countdown: String {
        if progress.offRouteSteps >= NavigationSession.offRouteSteps { return "Off route. Checking your position." }
        let steps = units.phrase(steps: progress.stepsToTurn)
        switch progress.turn {
        case .left, .right:
            return progress.stepsToTurn == 0 ? "Turn \(progress.turn.rawValue) now" : "Turn \(progress.turn.rawValue) in \(steps)"
        case .straight:
            return "Straight for \(steps)"
        case .arrive:
            return progress.stepsToTurn == 0 ? "Arriving" : "Arrive in \(steps)"
        case .floorChange:
            return progress.stepsToTurn == 0 ? "Change floors here" : "Change floors in \(steps)"
        }
    }

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 50, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 84, height: 84)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(LinearGradient(
                            colors: [TheiaTheme.ink, TheiaTheme.inkDeep],
                            startPoint: .top,
                            endPoint: .bottom
                        ))
                )
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) {
                Text(countdown)
                    .font(.title2.weight(.bold))
                ProgressView(value: progress.fraction)
                    .tint(TheiaTheme.ink)
                    .scaleEffect(x: 1, y: 2, anchor: .center)
                Text("\(progress.walked) of \(progress.total) steps")
                    .font(.subheadline)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(countdown). \(progress.walked) of \(progress.total) steps walked.")
    }
}
