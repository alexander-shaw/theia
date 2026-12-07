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

/// The user-facing Theia app. Later checkpoints switch between screens here.
struct TheiaAppView: View {
    var body: some View {
        HomeView()
            .background(TheiaTheme.background)
    }
}
