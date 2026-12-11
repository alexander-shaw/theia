import GameController
import SwiftUI
import UIKit

extension Notification.Name {
    /// Posted to make the key capture view take keyboard focus again (tapping buttons can steal it).
    static let theiaRefocusKeyboard = Notification.Name("theiaRefocusKeyboard")
}

/// Presenter keys. Arrows or W/A/S/D walk; F simulates a fall; L toggles the beacon signal; R repeats.
enum DemoKey: Equatable, Sendable {
    case walk(WalkSimulator.Direction)
    case fall
    case toggleSignal
    case repeatInstruction
    /// Ride the elevator or take the stairs (E).
    case ride
}

/// Receives keys from two independent sources and passes each press on once:
/// the GameController keyboard (works whatever has focus) and the UIKit key capture view (fallback).
@MainActor
final class KeyRouter {
    enum Source { case gameController, responder }

    var onKey: ((DemoKey) -> Void)?
    private var last: (key: DemoKey, source: Source, time: TimeInterval)?
    private var connectObserver: NSObjectProtocol?

    /// Within this window the same key from the other source is treated as the same press.
    static let duplicateWindow: TimeInterval = 0.15

    func handle(_ key: DemoKey, from source: Source, at time: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        if let last, last.key == key, last.source != source, time - last.time < Self.duplicateWindow {
            return
        }
        last = (key, source, time)
        onKey?(key)
    }

    /// Starts listening to the hardware keyboard through GameController.
    func start() {
        attach(GCKeyboard.coalesced)
        connectObserver = NotificationCenter.default.addObserver(
            forName: .GCKeyboardDidConnect,
            object: nil,
            queue: .main
        ) { [weak self] note in
            let keyboard = note.object as? GCKeyboard
            MainActor.assumeIsolated { self?.attach(keyboard) }
        }
    }

    private func attach(_ keyboard: GCKeyboard?) {
        keyboard?.keyboardInput?.keyChangedHandler = { @Sendable [weak self] _, _, keyCode, pressed in
            guard pressed, let key = Self.key(for: keyCode) else { return }
            Task { @MainActor in self?.handle(key, from: .gameController) }
        }
    }

    nonisolated static func key(for code: GCKeyCode) -> DemoKey? {
        switch code {
        case .upArrow, .keyW: return .walk(.north)
        case .downArrow, .keyS: return .walk(.south)
        case .leftArrow, .keyA: return .walk(.west)
        case .rightArrow, .keyD: return .walk(.east)
        case .keyF: return .fall
        case .keyL: return .toggleSignal
        case .keyR: return .repeatInstruction
        case .keyE: return .ride
        default: return nil
        }
    }

    nonisolated static func key(for code: UIKeyboardHIDUsage) -> DemoKey? {
        switch code {
        case .keyboardUpArrow, .keyboardW: return .walk(.north)
        case .keyboardDownArrow, .keyboardS: return .walk(.south)
        case .keyboardLeftArrow, .keyboardA: return .walk(.west)
        case .keyboardRightArrow, .keyboardD: return .walk(.east)
        case .keyboardF: return .fall
        case .keyboardL: return .toggleSignal
        case .keyboardR: return .repeatInstruction
        case .keyboardE: return .ride
        default: return nil
        }
    }
}

/// A tiny invisible view that receives hardware key presses through the responder chain (fallback path).
struct KeyCaptureView: UIViewRepresentable {
    let onKey: (DemoKey) -> Void

    func makeUIView(context: Context) -> KeyCaptureUIView {
        let view = KeyCaptureUIView()
        view.onKey = onKey
        return view
    }

    func updateUIView(_ uiView: KeyCaptureUIView, context: Context) {
        uiView.onKey = onKey
    }
}

final class KeyCaptureUIView: UIView {
    var onKey: ((DemoKey) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(refocus),
            name: .theiaRefocusKeyboard,
            object: nil
        )
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override var canBecomeFirstResponder: Bool { true }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil {
            becomeFirstResponder()
        }
    }

    @objc private func refocus() {
        if window != nil {
            becomeFirstResponder()
        }
    }

    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        var unhandled = Set<UIPress>()
        for press in presses {
            if let code = press.key?.keyCode, let key = KeyRouter.key(for: code) {
                onKey?(key)
            } else {
                unhandled.insert(press)
            }
        }
        if !unhandled.isEmpty {
            super.pressesBegan(unhandled, with: event)
        }
    }
}
