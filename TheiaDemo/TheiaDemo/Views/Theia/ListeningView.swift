import SwiftUI

/// Voice destination screen: live transcript, with typed and quick-phrase input as simulated voice.
struct ListeningView: View {
    @EnvironmentObject private var model: DemoModel
    @StateObject private var listener = SpeechListener()
    @State private var typedText = ""

    var body: some View {
        TheiaScreen(
            title: "Speak destination",
            subtitle: "Voice input",
            cardLabel: "Listening",
            headline: "Say a room name.",
            detail: "For example: \"Room 303\" or \"coffee shop\".",
            cardContent: AnyView(inputContent),
            actions: [
                TheiaAction(title: "Done speaking") {
                    let text = listener.stop()
                    model.handleSpokenText(text)
                },
                TheiaAction(title: "Cancel") {
                    _ = listener.stop()
                    model.log.record(.user, "Cancel pressed")
                    model.page = .home
                },
            ],
            audio: .listening(hint: "Say a room name."),
            onRepeat: { model.say("Say a room name, for example Room 303.") },
            onEmergency: { model.openEmergencyHelp() }
        )
        .onAppear {
            listener.hints = model.building.destinations.map(\.name)
            // Stops by itself when the person stops talking.
            listener.onFinished = { [weak model] text in
                model?.handleSpokenText(text)
                NotificationCenter.default.post(name: .theiaRefocusKeyboard, object: nil)
            }
            listener.start()
        }
        .onDisappear { _ = listener.stop() }
    }

    private var inputContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(listener.transcript.isEmpty ? "..." : listener.transcript)
                .font(.title2.weight(.semibold))
            if let problem = listener.problem {
                Text(problem).font(.callout)
            } else if listener.isListening {
                Label("Microphone on. Stop talking to finish.", systemImage: "mic.fill")
                    .font(.callout)
            }
            TextField("Type what you would say (simulated voice)", text: $typedText)
                .textFieldStyle(.roundedBorder)
                .submitLabel(.done)
                .onSubmit { finish(with: typedText) }
            Text("Simulated voice").font(.subheadline.weight(.semibold))
            VStack(spacing: 8) {
                quickButton("Say \"Room 303\"", phrase: "Room 303")
                quickButton("Say \"coffee shop\"", phrase: "coffee shop")
                quickButton("Say \"pizza\"", phrase: "pizza")
            }
        }
    }

    private func quickButton(_ title: String, phrase: String) -> some View {
        Button(title) { finish(with: phrase) }
            .buttonStyle(TheiaButtonStyle())
    }

    private func finish(with text: String) {
        _ = listener.stop()
        model.handleSpokenText(text)
        NotificationCenter.default.post(name: .theiaRefocusKeyboard, object: nil)
    }
}
