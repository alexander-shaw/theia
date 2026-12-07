import Foundation

/// A beacon after smoothing, with the distance Theia infers from the smoothed signal.
struct FilteredBeacon: Equatable {
    let beaconID: String
    let rawRSSI: Double
    let rssi: Double
    let distanceCells: Double
}

/// One-dimensional Kalman filter per beacon, smoothing signal strength over successive scans.
final class RSSIFilter {
    private struct State {
        var x: Double
        var p: Double
        var missed: Int
    }

    private let profile: RadioProfile
    private let processNoise: Double
    private let maxMissedScans: Int
    private var states: [String: State] = [:]

    init(profile: RadioProfile, processNoise: Double = 0.8, maxMissedScans: Int = 3) {
        self.profile = profile
        self.processNoise = processNoise
        self.maxMissedScans = maxMissedScans
    }

    func reset() {
        states = [:]
    }

    /// Filtered beacons heard in this scan, strongest first, ties by id.
    func update(_ scan: BeaconScan) -> [FilteredBeacon] {
        let measurementNoise = max(1.0, profile.noiseSigma * profile.noiseSigma)
        var seen: Set<String> = []
        var result: [FilteredBeacon] = []

        for sample in scan.samples {
            if !seen.insert(sample.beaconID).inserted { continue }
            let z = sample.rssi
            let state: State
            if var current = states[sample.beaconID] {
                current.p += processNoise
                let innovation = z - current.x
                if profile.noiseSigma == 0 {
                    // Noise-free signals need no smoothing.
                    current.x = z
                } else if abs(innovation) > 3.0 * (current.p + measurementNoise).squareRoot() {
                    // A jump far beyond the noise means the person really moved: follow it at once.
                    current.x = z
                    current.p = measurementNoise
                } else {
                    let gain = current.p / (current.p + measurementNoise)
                    current.x += gain * innovation
                    current.p = (1.0 - gain) * current.p
                }
                current.missed = 0
                state = current
            } else {
                state = State(x: z, p: measurementNoise, missed: 0)
            }
            states[sample.beaconID] = state
            let distance = profile.meters(forRSSI: state.x) / profile.metersPerCell
            result.append(FilteredBeacon(beaconID: sample.beaconID, rawRSSI: z, rssi: state.x, distanceCells: distance))
        }

        for id in Array(states.keys) where !seen.contains(id) {
            guard var state = states[id] else { continue }
            state.missed += 1
            if state.missed > maxMissedScans {
                states[id] = nil
            } else {
                states[id] = state
            }
        }

        return result.sorted {
            $0.rssi != $1.rssi ? $0.rssi > $1.rssi : $0.beaconID < $1.beaconID
        }
    }
}
