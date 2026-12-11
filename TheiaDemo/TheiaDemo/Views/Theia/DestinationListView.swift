import SwiftUI

/// "Choose a room" screen (WRS 4.1.2): a large, selectable list of every destination (FR-01, NFR-01).
struct DestinationListView: View {
    @EnvironmentObject private var model: DemoModel
    @State private var selectedID: String?

    private var rooms: [Location] {
        model.building.destinations
    }

    var body: some View {
        TheiaScreen(
            title: "Choose a room",
            subtitle: "Destination selection",
            cardLabel: "Available rooms",
            headline: "",
            detail: "",
            cardContent: AnyView(roomList),
            actions: [
                TheiaAction(title: "Start navigation", isEnabled: selectedID != nil) {
                    guard let id = selectedID else { return }
                    model.startNavigation(to: id)
                    model.page = .home
                },
                TheiaAction(title: "Go back") {
                    model.log.record(.user, "Go back pressed")
                    model.page = .home
                },
            ],
            audio: .listening(hint: "Say a button name."),
            onRepeat: {
                model.log.record(.user, "Repeat pressed")
                model.say("Choose a room. \(rooms.count) rooms available.")
            },
            onEmergency: { model.openEmergencyHelp() }
        )
    }

    private var roomList: some View {
        VStack(spacing: 8) {
            ForEach(rooms) { room in
                let isSelected = room.id == selectedID
                let floor = model.building.floor(at: room.point)?.name
                Button {
                    selectedID = room.id
                    model.log.record(.user, "Selected \(room.name)")
                    model.say("\(room.name) selected.")
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(room.name)
                        if let floor {
                            Text(floor).font(.subheadline.weight(.semibold)).opacity(0.85)
                        }
                    }
                }
                .buttonStyle(TheiaButtonStyle(
                    kind: isSelected ? .primary : .secondary,
                    symbol: isSelected ? "checkmark" : Self.symbol(room.kind)
                ))
                .accessibilityLabel("\(room.name), \(Self.kindWord(room.kind))\(floor.map { ", \($0)" } ?? "")")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    private static func symbol(_ kind: Location.Kind) -> String {
        switch kind {
        case .room: return "door.left.hand.open"
        case .amenity: return "star.fill"
        case .entrance: return "door.sliding.right.hand.open"
        case .junction: return "signpost.right"
        }
    }

    private static func kindWord(_ kind: Location.Kind) -> String {
        switch kind {
        case .room: return "room"
        case .amenity: return "amenity"
        case .entrance: return "entrance"
        case .junction: return "junction"
        }
    }
}
