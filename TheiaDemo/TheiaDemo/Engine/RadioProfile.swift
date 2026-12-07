import Foundation

/// Radio constants shared by the simulated beacons and Theia's processing.
/// The numbers are simulated: they stand in for what a real phone and beacon pair would measure.
struct RadioProfile: Equatable {
    /// Signal strength in dBm measured at 1 m from a beacon.
    var txPowerAt1m: Double = -59
    var pathLossExponent: Double = 2.0
    /// One walking step in meters.
    var metersPerCell: Double = 0.75
    /// Loss in dB for each non-walkable cell the signal crosses.
    var wallLossPerCell: Double = 4.0
    var maxWallLoss: Double = 20.0
    /// Standard deviation of the Gaussian measurement noise in dB.
    var noiseSigma: Double = 2.0
    /// Weaker signals are not heard.
    var sensitivity: Double = -95.0

    static let standard = RadioProfile()
    static let noiseless = RadioProfile(noiseSigma: 0)

    /// Log-distance path loss. Distances under 0.1 m are treated as 0.1 m.
    func rssi(atMeters d: Double) -> Double {
        txPowerAt1m - 10.0 * pathLossExponent * log10(max(d, 0.1))
    }

    /// Inverse of `rssi(atMeters:)`.
    func meters(forRSSI rssi: Double) -> Double {
        pow(10.0, (txPowerAt1m - rssi) / (10.0 * pathLossExponent))
    }
}
