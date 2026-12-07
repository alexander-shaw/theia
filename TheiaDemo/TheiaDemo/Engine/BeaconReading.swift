import Foundation

/// What the phone's beacon scanner reports at one moment. This is the only input Theia gets about where the person is.
enum BeaconReading: Equatable {
    /// Beacon identifiers in range, strongest (nearest) first.
    case beacons([String])
    /// The scanner works but no known beacon is in range.
    case none
    /// The beacon signal is unavailable (scanner off or blocked).
    case unavailable
}
