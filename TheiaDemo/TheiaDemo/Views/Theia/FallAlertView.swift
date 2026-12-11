import SwiftUI

/// Shown during the fall alert countdown (FR-13, FR-14). Listens hands-free for "I'm okay" or
/// "Call for help", because someone who has fallen may not be able to reach the screen.
struct FallAlertView: View {
    @EnvironmentObject private var model: DemoModel
    @StateObject private var listener = SpeechListener()
    @State private var waitTask: Task<Void, Never>?
    @State private var listenStartedAt = Date.distantPast

    var body: some View {
        TheiaScreen(
            title: "Fall detected",
            subtitle: "Simulated fall",
            tone: .alert,
            cardLabel: "Are you okay?",
            headline: "Opening Phone in \(model.fallSecondsLeft) seconds",
            detail: "Say or tap I'm okay to cancel. Theia opens the Phone app; you complete the call.",
            cardContent: AnyView(voicePanel),
            actions: [
                TheiaAction(title: "I'm okay") { model.imOkay() },
                TheiaAction(title: "Call for help now") { model.callForHelp() },
            ],
            audio: listener.isListening
                ? .listening(hint: "Say I'm okay, or call for help.")
                : .speaking(hint: "Say I'm okay to cancel."),
            onRepeat: { model.say("Opening the phone in \(model.fallSecondsLeft) seconds unless you say I'm okay.") },
            onEmergency: { model.openEmergencyHelp() }
        )
        .onAppear { listenWhenQuiet() }
        .onDisappear {
            waitTask?.cancel()
            _ = listener.stop()
        }
        .onChange(of: listener.isListening) { _, listening in
            // Recognition can end on its own (silence, time limit); keep listening while the alert is up.
            if !listening, listener.problem == nil, model.emergency == .fallAlert { listenWhenQuiet() }
        }
    }

    private var voicePanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            if listener.isListening {
                Label(listener.transcript.isEmpty ? "Listening..." : listener.transcript, systemImage: "mic.fill")
                    .font(.title3.weight(.semibold))
            }
            if let problem = listener.problem {
                Text(problem).font(.callout)
            }
            Text("Simulated voice").font(.subheadline.weight(.semibold))
            VStack(spacing: 8) {
                ForEach(["I'm okay", "Call for help", "I'm not okay"], id: \.self) { phrase in
                    Button("Say \"\(phrase)\"") { reply(phrase) }
                        .buttonStyle(TheiaButtonStyle())
                }
            }
        }
    }

    /// Starts listening once Theia has stopped speaking, so the microphone does not hear Theia's own prompt.
    private func listenWhenQuiet() {
        waitTask?.cancel()
        waitTask = Task { @MainActor in
            while model.speaker.isSpeaking {
                try? await Task.sleep(nanoseconds: 250_000_000)
                if Task.isCancelled { return }
            }
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard !Task.isCancelled, model.emergency == .fallAlert, !listener.isListening else { return }
            listener.hints = ["I'm okay", "call for help", "I'm not okay"]
            listener.onFinished = { text in heard(text) }
            listenStartedAt = Date()
            listener.start()
        }
    }

    private func heard(_ text: String) {
        // Anything heard while Theia was speaking may be Theia's own voice: ignore it and listen again.
        if model.speaker.isSpeaking || model.lastSpokenAt > listenStartedAt {
            model.log.record(.system, "Fall alert: ignored speech heard while Theia was speaking")
            listenWhenQuiet()
            return
        }
        model.handleFallAlertVoice(text)
        if model.emergency == .fallAlert { listenWhenQuiet() }
    }

    private func reply(_ phrase: String) {
        waitTask?.cancel()
        if listener.isListening { _ = listener.stop() }
        model.handleFallAlertVoice(phrase)
        NotificationCenter.default.post(name: .theiaRefocusKeyboard, object: nil)
        if model.emergency == .fallAlert { listenWhenQuiet() }
    }
}
