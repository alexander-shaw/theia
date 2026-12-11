import SwiftUI
import UIKit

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
        case .listening: return "mic.fill"
        case .speaking: return "speaker.wave.2.fill"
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
    /// Header color: standard, caution or alert. Shape and text still carry the meaning.
    var tone: TheiaTone = .standard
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
            VStack(alignment: .leading, spacing: 0) {
                header
                VStack(alignment: .leading, spacing: TheiaTheme.spacing) {
                    mainCard
                    if !actions.isEmpty {
                        Text("Actions")
                            .font(.subheadline.weight(.heavy))
                            .textCase(.uppercase)
                            .padding(.top, 4)
                            .accessibilityAddTraits(.isHeader)
                        ForEach(Array(actions.enumerated()), id: \.element.id) { index, action in
                            Button(action.title, action: action.perform)
                                .buttonStyle(TheiaButtonStyle(
                                    kind: kind(for: action, at: index),
                                    symbol: TheiaTheme.symbol(for: action.title)
                                ))
                                .disabled(!action.isEnabled)
                                .opacity(action.isEnabled ? 1 : 0.5)
                        }
                    }
                    AudioStatusCard(audio: audio)
                    helpBar
                    // NFR-08: always tell people this is a prototype with simulated capabilities.
                    Label(
                        "Prototype, not a medical device. Location, obstacles, falls and calls are simulated.",
                        systemImage: "info.circle"
                    )
                        .font(.footnote)
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 24)
            }
            .foregroundStyle(TheiaTheme.ink)
        }
        .background(TheiaTheme.page)
        .onAppear {
            // Move VoiceOver focus to the new screen's title (NFR-01).
            UIAccessibility.post(notification: .screenChanged, argument: nil)
        }
    }

    private func kind(for action: TheiaAction, at index: Int) -> TheiaButtonStyle.Kind {
        if action.title.lowercased().hasPrefix("call for help") { return .danger }
        return index == 0 ? .primary : .secondary
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: tone.symbol)
                    .font(.footnote.weight(.bold))
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Color.white.opacity(0.18)))
                    .accessibilityHidden(true)
                Text("THEIA")
                    .font(.footnote.weight(.heavy))
                    .tracking(2)
                    .accessibilityHidden(true)
            }
            Text(title == "THEIA" ? "Welcome" : title)
                .font(.largeTitle.weight(.heavy))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel(title)
                .accessibilityAddTraits(.isHeader)
            Text(subtitle)
                .font(.callout.weight(.semibold))
                .opacity(0.9)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 22)
        .background(
            UnevenRoundedRectangle(bottomLeadingRadius: 26, bottomTrailingRadius: 26, style: .continuous)
                .fill(LinearGradient(
                    colors: [tone.color, tone.color.opacity(0.85)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
        )
    }

    private var mainCard: some View {
        TheiaCard {
            VStack(alignment: .leading, spacing: 10) {
                Text(cardLabel)
                    .font(.subheadline.weight(.heavy))
                    .textCase(.uppercase)
                    .tracking(0.5)
                if !headline.isEmpty {
                    Text(headline)
                        .font(.largeTitle.weight(.bold))
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !detail.isEmpty {
                    Text(detail).font(.body)
                }
                if let cardContent {
                    cardContent
                }
            }
        }
        .accessibilityElement(children: cardContent == nil ? .combine : .contain)
    }

    private var helpBar: some View {
        HStack(spacing: 10) {
            Button("Repeat", action: onRepeat)
                .buttonStyle(TheiaButtonStyle(kind: .secondary, symbol: "arrow.counterclockwise"))
                .frame(maxWidth: 150)
                .accessibilityHint("Repeats the current instruction aloud.")
            Button("Emergency help", action: onEmergency)
                .buttonStyle(TheiaButtonStyle(kind: .danger, symbol: "sos"))
                .accessibilityHint("Opens emergency help. No real call is placed in this prototype.")
        }
    }
}

/// Listening / speaking indicator with a gently pulsing icon. The text says the state, so the
/// animation is decoration only.
struct AudioStatusCard: View {
    let audio: AudioStatus
    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TheiaCard(padding: 12) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(TheiaTheme.ink.opacity(0.15))
                        .frame(width: 44, height: 44)
                        .scaleEffect(pulse ? 1.25 : 0.9)
                        .opacity(pulse ? 0.2 : 0.8)
                    Circle()
                        .fill(TheiaTheme.ink)
                        .frame(width: 36, height: 36)
                    Image(systemName: audio.symbol)
                        .font(.callout.weight(.bold))
                        .foregroundStyle(.white)
                }
                .frame(width: 48, height: 48)
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(audio.title).font(.headline)
                    Text(audio.hint).font(.subheadline)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { pulse = true }
        }
    }
}
