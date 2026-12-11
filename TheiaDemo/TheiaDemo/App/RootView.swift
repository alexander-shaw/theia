import SwiftUI

/// On the iPhone Simulator (the target) the Theia interface and the presenter simulation are two tabs.
/// On a wide screen (iPad Simulator, landscape) they are shown side by side instead.
struct RootView: View {
    /// Minimum window width for the side-by-side layout.
    static let sideBySideMinWidth: CGFloat = 900
    /// Width of the phone-sized Theia pane in the side-by-side layout.
    static let phoneWidth: CGFloat = 390
    /// Width of the black bezel drawn around the phone-sized pane.
    static let phoneBezel: CGFloat = 10

    /// Not observed on purpose: the root only routes keys, so model changes do not rebuild the whole layout.
    let model: DemoModel
    /// Launch with `-showPresenter` to open on the Presenter tab (handy for screenshots).
    @State private var tab = ProcessInfo.processInfo.arguments.contains("-showPresenter") ? 1 : 0

    var body: some View {
        GeometryReader { geo in
            if geo.size.width >= Self.sideBySideMinWidth {
                HStack(spacing: 0) {
                    VStack(spacing: 10) {
                        PhoneFrame {
                            TheiaAppView()
                        }
                        Label("Theia on iPhone", systemImage: "iphone")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.85))
                        PresenterKeyHintBar()
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .padding(.horizontal, 18)
                    }
                    .padding(.vertical, 14)
                    .frame(width: Self.phoneWidth + 2 * Self.phoneBezel + 36)
                    .frame(maxHeight: .infinity)
                    .background(
                        LinearGradient(
                            colors: [TheiaTheme.inkDeep, TheiaTheme.ink],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .ignoresSafeArea()
                    )
                    PresenterView(model: model)
                }
            } else {
                TabView(selection: $tab) {
                    VStack(spacing: 0) {
                        TheiaAppView()
                        PresenterKeyHintBar()
                    }
                    .tabItem { Label("Theia", systemImage: "iphone") }
                        .tag(0)
                    PresenterView(model: model)
                        .tabItem { Label("Presenter", systemImage: "map") }
                        .tag(1)
                }
                .onChange(of: tab) { _, _ in
                    // Switching tabs takes keyboard focus; hand it back to the key capture view.
                    NotificationCenter.default.post(name: .theiaRefocusKeyboard, object: nil)
                }
            }
        }
        .background(
            KeyCaptureView { [model] key in model.keys.handle(key, from: .responder) }
                .frame(width: 1, height: 1)
        )
    }
}

/// A phone-shaped frame around the Theia app in the side-by-side layout, so the audience sees
/// exactly what the user's phone shows. Decoration only: hidden from VoiceOver.
struct PhoneFrame<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            statusBar
            content
        }
        .frame(width: RootView.phoneWidth)
        .background(TheiaTheme.page)
        .clipShape(RoundedRectangle(cornerRadius: 44, style: .continuous))
        .padding(RootView.phoneBezel)
        .background(
            RoundedRectangle(cornerRadius: 54, style: .continuous)
                .fill(Color.black)
                .shadow(color: .black.opacity(0.45), radius: 18, y: 10)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 54, style: .continuous)
                .stroke(Color(white: 0.35), lineWidth: 1.5)
        )
    }

    private var statusBar: some View {
        ZStack {
            TheiaTheme.ink
            HStack {
                Text("9:41").font(.footnote.weight(.semibold))
                Spacer()
                Image(systemName: "wave.3.right")
                Image(systemName: "wifi")
                Image(systemName: "battery.100")
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 26)
            Capsule()
                .fill(Color.black)
                .frame(width: 110, height: 30)
        }
        .frame(height: 44)
        .accessibilityHidden(true)
    }
}

/// Presenter strip under the Theia screen while navigating: which key walks the simulated person along
/// Theia's route. Not part of the Theia app; it is labeled as a presenter aid.
struct PresenterKeyHintBar: View {
    @EnvironmentObject private var model: DemoModel

    var body: some View {
        if model.keyHint != .none {
            HStack(spacing: 8) {
                Image(systemName: "keyboard")
                Text("Presenter").font(.caption.weight(.bold)).textCase(.uppercase)
                Text(model.keyHint.text).font(.callout.weight(.semibold))
                Spacer(minLength: 0)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(Color.orange.opacity(0.9))
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Presenter hint: \(model.keyHint.text)")
        }
    }
}

/// The user-facing Theia app. Active navigation takes precedence over the Home screen.
struct TheiaAppView: View {
    @EnvironmentObject private var model: DemoModel

    var body: some View {
        screen
            .background(TheiaTheme.background)
    }

    @ViewBuilder
    private var idlePage: some View {
        switch model.page {
        case .home:
            HomeView()
        case .destinations:
            DestinationListView()
        case .listening:
            ListeningView()
        case .confirm(let id):
            ConfirmDestinationView(destinationID: id)
        case .notUnderstood(let heard):
            NotUnderstoodView(heard: heard)
        }
    }

    @ViewBuilder
    private var screen: some View {
        if let emergency = model.emergency {
            emergencyScreen(emergency)
        } else if model.showsDisclaimer {
            DisclaimerView()
        } else if let step = model.setupStep {
            SetupView(step: step)
        } else {
            navigationScreen
        }
    }

    @ViewBuilder
    private func emergencyScreen(_ emergency: EmergencyScreen) -> some View {
        switch emergency {
        case .help:
            EmergencyHelpView()
        case .fallAlert:
            FallAlertView()
        case .phone(let reason):
            PhoneHandoffView(reason: reason)
        }
    }

    @ViewBuilder
    private var navigationScreen: some View {
        switch model.navState {
        case .idle:
            idlePage
        case .findingLocation:
            FindingLocationView()
        case .navigating:
            if model.navObstacle != nil {
                ObstacleView()
            } else {
                TheiaNavigationView()
            }
        case .arrived:
            ArrivalView()
        case .failed:
            NavigationFailedView()
        case .locationLost:
            LocationLostView()
        }
    }
}
