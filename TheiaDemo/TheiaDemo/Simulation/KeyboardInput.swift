import SwiftUI
import UIKit

extension Notification.Name {
    /// Posted to make the key capture view take keyboard focus again (tapping buttons can steal it).
    static let theiaRefocusKeyboard = Notification.Name("theiaRefocusKeyboard")
}

/// A tiny invisible view that receives hardware arrow key presses and reports them as directions.
struct KeyCaptureView: UIViewRepresentable {
    let onArrow: (WalkSimulator.Direction) -> Void

    func makeUIView(context: Context) -> KeyCaptureUIView {
        let view = KeyCaptureUIView()
        view.onArrow = onArrow
        return view
    }

    func updateUIView(_ uiView: KeyCaptureUIView, context: Context) {
        uiView.onArrow = onArrow
    }
}

final class KeyCaptureUIView: UIView {
    var onArrow: ((WalkSimulator.Direction) -> Void)?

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
            switch press.key?.keyCode {
            case .keyboardUpArrow: onArrow?(.north)
            case .keyboardDownArrow: onArrow?(.south)
            case .keyboardLeftArrow: onArrow?(.west)
            case .keyboardRightArrow: onArrow?(.east)
            default: unhandled.insert(press)
            }
        }
        if !unhandled.isEmpty {
            super.pressesBegan(unhandled, with: event)
        }
    }
}
