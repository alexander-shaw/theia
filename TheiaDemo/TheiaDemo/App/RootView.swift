import SwiftUI

/// On the iPhone Simulator (the target) the Theia interface and the presenter simulation are two tabs.
/// On a wide screen (iPad Simulator, landscape) they are shown side by side instead.
struct RootView: View {
    /// Minimum window width for the side-by-side layout.
    static let sideBySideMinWidth: CGFloat = 900
    /// Width of the phone-sized Theia pane in the side-by-side layout.
    static let phoneWidth: CGFloat = 390

    /// Not observed on purpose: the root only routes keys, so model changes do not rebuild the whole layout.
    let model: DemoModel
    @State private var tab = 0

    var body: some View {
        GeometryReader { geo in
            if geo.size.width >= Self.sideBySideMinWidth {
                HStack(spacing: 0) {
                    TheiaAppView()
                        .frame(width: Self.phoneWidth)
                        .overlay(alignment: .trailing) {
                            Rectangle().fill(TheiaTheme.border).frame(width: 2)
                        }
                    PresenterView(model: model)
                }
            } else {
                TabView(selection: $tab) {
                    TheiaAppView()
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
