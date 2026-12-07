import AVFoundation
import Speech

/// Listens to the microphone and turns speech into text. Failures never crash: they set `problem`
/// so the screen can fall back to typed input.
@MainActor
final class SpeechListener: ObservableObject {
    @Published private(set) var transcript: String = ""
    @Published private(set) var isListening: Bool = false
    @Published private(set) var problem: String?

    /// Words that are likely to be said (room names), to help recognition.
    var hints: [String] = []
    /// Called with the transcript when the person stops talking, so they do not have to press Done.
    var onFinished: ((String) -> Void)?
    /// Seconds of silence after speech that end listening.
    static let silenceTimeout: Double = 1.4
    private var silenceTask: Task<Void, Never>?

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private let audioEngine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var tapInstalled = false
    private static let unavailable = "Speech recognition is not available. Type the room name instead."

    func start() {
        guard !isListening else { return }
        transcript = ""
        problem = nil
        // Callbacks arrive on background queues, so they are Sendable and hop to the main actor.
        SFSpeechRecognizer.requestAuthorization { @Sendable [weak self] status in
            let authorized = status == .authorized
            Task { @MainActor in self?.authorizationFinished(authorized) }
        }
    }

    private func authorizationFinished(_ authorized: Bool) {
        guard authorized else {
            problem = "Speech recognition is not allowed. Type the room name instead."
            return
        }
        AVAudioApplication.requestRecordPermission { @Sendable [weak self] granted in
            Task { @MainActor in self?.recordPermissionFinished(granted) }
        }
    }

    private func recordPermissionFinished(_ granted: Bool) {
        if granted {
            beginRecognition()
        } else {
            problem = "Microphone access is not allowed. Type the room name instead."
        }
    }

    /// Ends listening and returns what was heard so far.
    func stop() -> String {
        silenceTask?.cancel()
        silenceTask = nil
        endAudio()
        isListening = false
        return transcript
    }

    private func finishAutomatically() {
        guard isListening else { return }
        let text = stop()
        guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        onFinished?(text)
    }

    private func beginRecognition() {
        guard !isListening else { return }
        guard let recognizer, recognizer.isAvailable else {
            problem = Self.unavailable
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            let input = audioEngine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0 else {
                problem = Self.unavailable
                return
            }
            let newRequest = SFSpeechAudioBufferRecognitionRequest()
            newRequest.shouldReportPartialResults = true
            newRequest.contextualStrings = hints
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { @Sendable buffer, _ in
                newRequest.append(buffer)
            }
            tapInstalled = true
            audioEngine.prepare()
            try audioEngine.start()
            request = newRequest
            task = recognizer.recognitionTask(with: newRequest) { @Sendable [weak self] result, error in
                let text = result?.bestTranscription.formattedString
                let finished = error != nil || (result?.isFinal ?? false)
                Task { @MainActor in self?.recognitionUpdate(text: text, finished: finished) }
            }
            isListening = true
        } catch {
            endAudio()
            problem = Self.unavailable
        }
    }

    private func recognitionUpdate(text: String?, finished: Bool) {
        guard isListening else { return }
        if let text, text != transcript {
            transcript = text
            silenceTask?.cancel()
            silenceTask = Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: UInt64(Self.silenceTimeout * 1_000_000_000))
                guard !Task.isCancelled else { return }
                self?.finishAutomatically()
            }
        }
        if finished {
            finishAutomatically()
            isListening = false
        }
    }

    private func endAudio() {
        if audioEngine.isRunning {
            audioEngine.stop()
        }
        if tapInstalled {
            audioEngine.inputNode.removeTap(onBus: 0)
            tapInstalled = false
        }
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        SystemSpeaker.configurePlayback()
    }
}
