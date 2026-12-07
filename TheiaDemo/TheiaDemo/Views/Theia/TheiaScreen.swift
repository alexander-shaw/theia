import SwiftUI

/// Whether Theia is currently listening for speech or speaking.
enum AudioStatus: Equatable {
    case listening(hint: String)
    case speaking(hint: String)

    var title: String {
        switch self {
        case .listening: return "Listening..."
        case .speaking: return "Speaking..."
        }
    }

    var hint: String {
        switch self {
        case .listening(let hint), .speaking(let hint): return hint
        }
    }

    var symbol: String {
        switch self {
        case .listening: return "mic"
        case .speaking: return "speaker.wave.2"
        }
    }
}

struct TheiaAction: Identifiable {
    let title: String
    var isEnabled: Bool = true
    var id: String { title }
    let perform: () -> Void
}

/// Shared layout used by every Theia screen in the mockups:
/// title, subtitle, main message card, actions, audio status, and the Repeat / Emergency help bar.
struct TheiaScreen: View {
    let title: String
    let subtitle: String
    let cardLabel: String
    let headline: String
    let detail: String
    /// Optional extra content shown inside the main card (for example a list of rooms).
    var cardContent: AnyView? = nil
    let actions: [TheiaAction]
    let audio: AudioStatus
    let onRepeat: () -> Void
    let onEmergency: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: TheiaTheme.spacing) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.title.weight(.heavy))
                        .accessibilityAddTraits(.isHeader)
                    Text(subtitle)
                        .font(.subheadline)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text(cardLabel).font(.headline)
                    if !headline.isEmpty {
                        Text(headline).font(.largeTitle.weight(.bold))
                    }
                    if !detail.isEmpty {
                        Text(detail).font(.body)
                    }
                    if let cardContent {
                        cardContent
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .overlay(RoundedRectangle(cornerRadius: TheiaTheme.corner).stroke(TheiaTheme.border, lineWidth: 2))
                .accessibilityElement(children: cardContent == nil ? .combine : .contain)

                if !actions.isEmpty {
                    Text("Actions")
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(actions) { action in
                        Button(action.title, action: action.perform)
                            .buttonStyle(TheiaButtonStyle())
                            .disabled(!action.isEnabled)
                            .opacity(action.isEnabled ? 1 : 0.45)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Label(audio.title, systemImage: audio.symbol).font(.headline)
                    Text(audio.hint).font(.subheadline)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .overlay(RoundedRectangle(cornerRadius: TheiaTheme.corner).stroke(TheiaTheme.border, lineWidth: 2))
                .accessibilityElement(children: .combine)

                HStack(spacing: 10) {
                    Button("Repeat", action: onRepeat)
                        .buttonStyle(TheiaButtonStyle())
                        .frame(maxWidth: 120)
                    Button("Emergency help", action: onEmergency)
                        .buttonStyle(TheiaButtonStyle())
                }
            }
            .padding(20)
            .foregroundStyle(TheiaTheme.ink)
        }
        .background(TheiaTheme.background)
    }
}
