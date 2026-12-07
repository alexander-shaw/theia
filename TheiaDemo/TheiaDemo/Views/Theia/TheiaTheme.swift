import SwiftUI

/// Visual style taken from the Phase I mockups: dark teal text and outlines on white,
/// large bold type, generous spacing, no meaning carried by color alone (NFR-02).
enum TheiaTheme {
    static let ink = Color(red: 0.07, green: 0.24, blue: 0.29)
    static let background = Color.white
    static let border = Color(red: 0.07, green: 0.24, blue: 0.29)
    static let pressed = Color(red: 0.86, green: 0.92, blue: 0.93)
    static let corner: CGFloat = 4
    static let spacing: CGFloat = 14
}

/// Full-width outlined action button used for every action on every screen.
struct TheiaButtonStyle: ButtonStyle {
    /// Larger than Apple's 44 pt minimum touch target, and text wraps at large Dynamic Type sizes.
    static let minHeight: CGFloat = 56

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.bold))
            .foregroundStyle(TheiaTheme.ink)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: Self.minHeight, alignment: .leading)
            .padding(.horizontal, 12)
            .background(configuration.isPressed ? TheiaTheme.pressed : TheiaTheme.background)
            .overlay(
                RoundedRectangle(cornerRadius: TheiaTheme.corner)
                    .stroke(TheiaTheme.border, lineWidth: 2)
            )
            .contentShape(Rectangle())
    }
}
