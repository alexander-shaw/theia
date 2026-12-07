import Foundation

/// Presenter-facing log of everything the simulation and Theia do:
/// beacon events, location updates, navigation decisions, speech and user actions.
final class EventLog: ObservableObject {
    enum Kind: String, CaseIterable {
        case system = "SYSTEM"
        case user = "USER"
        case beacon = "BEACON"
        case location = "LOCATION"
        case navigation = "NAV"
        case speech = "SPEECH"
        case emergency = "EMERGENCY"
    }

    struct Entry: Identifiable, Equatable {
        let id: Int
        let time: Date
        let kind: Kind
        let message: String
    }

    /// Oldest entries are dropped once the log grows past this size.
    let capacity: Int
    @Published private(set) var entries: [Entry] = []
    private var nextID = 0
    private let clock: () -> Date

    init(capacity: Int = 500, clock: @escaping () -> Date = Date.init) {
        self.capacity = max(1, capacity)
        self.clock = clock
    }

    func record(_ kind: Kind, _ message: String) {
        let entry = Entry(id: nextID, time: clock(), kind: kind, message: message)
        nextID += 1
        entries.append(entry)
        if entries.count > capacity {
            entries.removeFirst(entries.count - capacity)
        }
    }

    func entries(of kind: Kind) -> [Entry] {
        entries.filter { $0.kind == kind }
    }

    func clear() {
        entries.removeAll()
    }
}
