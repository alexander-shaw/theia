import SwiftUI

/// On the iPhone Simulator (the target) the Theia interface and the presenter simulation are two tabs.
/// On a wide screen (iPad Simulator, landscape) they are shown side by side instead.
struct RootView: View {
    /// Minimum window width for the side-by-side layout.
    static let sideBySideMinWidth: CGFloat = 900
    /// Width of the phone-sized Theia pane in the side-by-side layout.
    static let phoneWidth: CGFloat = 390

    @EnvironmentObject private var model: DemoModel

    var body: some View {
        GeometryReader { geo in
            if geo.size.width >= Self.sideBySideMinWidth {
                HStack(spacing: 0) {
                    TheiaAppView()
                        .frame(width: Self.phoneWidth)
                        .overlay(alignment: .trailing) {
                            Rectangle().fill(TheiaTheme.border).frame(width: 2)
                        }
                    PresenterView()
                }
            } else {
                TabView {
                    TheiaAppView()
                        .tabItem { Label("Theia", systemImage: "iphone") }
                    PresenterView()
                        .tabItem { Label("Presenter", systemImage: "map") }
                }
            }
        }
        .background(
            KeyCaptureView { direction in model.simulator.move(direction) }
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
