import SwiftUI

/// Visual style built on the Phase I mockups: dark teal on white, large bold type, generous spacing.
/// Every text/background pair is at least 4.5:1 contrast, and no meaning is carried by color alone (NFR-02):
/// each action also has a text label and an icon.
enum TheiaTheme {
    static let ink = Color(red: 0.07, green: 0.24, blue: 0.29)
    static let inkDeep = Color(red: 0.03, green: 0.14, blue: 0.18)
    static let background = Color.white
    /// Page color behind the cards.
    static let page = Color(red: 0.94, green: 0.96, blue: 0.96)
    static let border = Color(red: 0.07, green: 0.24, blue: 0.29)
    static let pressed = Color(red: 0.86, green: 0.92, blue: 0.93)
    /// Soft tint used for secondary surfaces.
    static let tint = Color(red: 0.89, green: 0.94, blue: 0.95)
    /// Emergency red: white text on it is above 6:1 contrast.
    static let danger = Color(red: 0.70, green: 0.07, blue: 0.11)
    /// Caution amber, dark enough for white text.
    static let caution = Color(red: 0.55, green: 0.33, blue: 0.0)
    static let corner: CGFloat = 16
    static let spacing: CGFloat = 14

    /// SF Symbol for an action, from its title, so every button has an icon as well as text.
    static func symbol(for title: String) -> String {
        let t = title.lowercased()
        if t.hasPrefix("call for help") { return "phone.fill" }
        if t.hasPrefix("close phone") { return "phone.down.fill" }
        if t.hasPrefix("speak") || t == "voice command" { return "mic.fill" }
        if t == "done speaking" { return "checkmark.bubble.fill" }
        if t.hasPrefix("browse") || t.hasPrefix("choose") { return "list.bullet" }
        if t.hasPrefix("start navigation") { return "location.north.line.fill" }
        if t.hasPrefix("stop") || t.hasPrefix("cancel") { return "xmark" }
        if t.hasPrefix("go back") { return "chevron.left" }
        if t.hasPrefix("go home") { return "house.fill" }
        if t.hasPrefix("try again") { return "arrow.counterclockwise" }
        if t.hasPrefix("i'm okay") { return "checkmark" }
        if t.hasPrefix("find location") { return "location.magnifyingglass" }
        if t.hasPrefix("say") { return "quote.bubble" }
        if t == "settings" { return "gearshape.fill" }
        if t.hasPrefix("privacy") { return "lock.shield.fill" }
        if t == "i understand" { return "checkmark.shield.fill" }
        if t.hasPrefix("english") { return "globe" }
        if ["steps", "feet", "meters"].contains(t) { return "ruler" }
        if t.hasPrefix("save") { return "checkmark.circle.fill" }
        if t.hasPrefix("change") { return "pencil" }
        if t.hasPrefix("remove") { return "person.crop.circle.badge.minus" }
        if t.hasPrefix("close settings") { return "xmark" }
        if t.hasPrefix("fill in") { return "person.crop.circle.badge.plus" }
        return "chevron.right"
    }
}

/// Header color for a screen: standard teal, caution (obstacle, location lost) or alert (fall, emergency).
enum TheiaTone {
    case standard, caution, alert

    var color: Color {
        switch self {
        case .standard: return TheiaTheme.ink
        case .caution: return TheiaTheme.caution
        case .alert: return TheiaTheme.danger
        }
    }

    var symbol: String {
        switch self {
        case .standard: return "eye"
        case .caution: return "exclamationmark.triangle.fill"
        case .alert: return "cross.case.fill"
        }
    }
}

/// Full-width action button used on every screen. Primary actions are filled, others outlined,
/// and emergency actions are filled red. All are at least 56 pt tall (above Apple's 44 pt minimum),
/// and text wraps at large Dynamic Type sizes.
struct TheiaButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, danger }

    static let minHeight: CGFloat = 56

    var kind: Kind = .secondary
    var symbol: String? = nil

    private var fill: Color {
        switch kind {
        case .primary: return TheiaTheme.ink
        case .secondary: return TheiaTheme.background
        case .danger: return TheiaTheme.danger
        }
    }

    private var foreground: Color {
        kind == .secondary ? TheiaTheme.ink : .white
    }

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.body.weight(.bold))
                    .frame(width: 34, height: 34)
                    .background(
                        Circle().fill(kind == .secondary ? TheiaTheme.tint : Color.white.opacity(0.18))
                    )
                    .accessibilityHidden(true)
            }
            configuration.label
                .font(.body.weight(.bold))
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .foregroundStyle(foreground)
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: Self.minHeight, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(fill)
                .shadow(color: kind == .secondary ? .clear : fill.opacity(0.35), radius: 6, y: 3)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(kind == .secondary ? TheiaTheme.border : Color.clear, lineWidth: 2)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.black.opacity(configuration.isPressed ? 0.12 : 0))
        )
        .scaleEffect(configuration.isPressed ? 0.98 : 1)
        .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
        .contentShape(Rectangle())
    }
}

/// White rounded card with a soft shadow, used for the main message and the audio status.
struct TheiaCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: TheiaTheme.corner, style: .continuous)
                    .fill(TheiaTheme.background)
                    .shadow(color: Color.black.opacity(0.08), radius: 10, y: 4)
            )
            .overlay(
                RoundedRectangle(cornerRadius: TheiaTheme.corner, style: .continuous)
                    .stroke(TheiaTheme.border.opacity(0.25), lineWidth: 1)
            )
    }
}
