import Foundation

/// Live view of Theia's signal processing, for the presenter dashboard.
/// Kept apart from `DemoModel` so five scans a second redraw only the dashboard, not the Theia screen.
/// `truth` and `errorMeters` come from the simulation side and are shown only to the presenter.
@MainActor
final class SignalMonitor: ObservableObject {
    struct Line: Identifiable, Equatable {
        enum Quality: Equatable {
            case good, fair, poor, noFix, lost
        }

        let id: Int
        let time: Date
        let text: String
        let quality: Quality
    }

    /// Number of stream lines kept.
    static let streamCapacity = 40
    /// Window used for the fixes-per-second rate.
    static let rateWindow: TimeInterval = 2

    @Published private(set) var fix: PositionFix?
    @Published private(set) var truth: GridPoint?
    @Published private(set) var errorMeters: Double?
    @Published private(set) var processingMillis: Double = 0
    @Published private(set) var fixesPerSecond: Double = 0
    @Published private(set) var scanCount = 0
    @Published private(set) var heardCount = 0
    @Published private(set) var signalAvailable = true
    @Published private(set) var stream: [Line] = []

    let metersPerCell: Double
    private var fixTimes: [TimeInterval] = []
    private var nextLineID = 0

    init(metersPerCell: Double) {
        self.metersPerCell = metersPerCell
    }

    /// Records the result of one scan.
    func record(
        fix: PositionFix?,
        truth: GridPoint,
        millis: Double,
        heard: Int,
        signalAvailable: Bool,
        at time: Date = Date(),
        uptime: TimeInterval = ProcessInfo.processInfo.systemUptime
    ) {
        scanCount += 1
        self.fix = fix
        self.truth = truth
        processingMillis = millis
        heardCount = heard
        self.signalAvailable = signalAvailable

        var error: Double?
        if let fix {
            let dx = fix.point.x - Double(truth.x)
            let dy = fix.point.y - Double(truth.y)
            error = (dx * dx + dy * dy).squareRoot() * metersPerCell
            fixTimes.append(uptime)
        }
        errorMeters = error
        fixTimes.removeAll { uptime - $0 > Self.rateWindow }
        fixesPerSecond = Double(fixTimes.count) / Self.rateWindow

        append(line(fix: fix, error: error, millis: millis, heard: heard, signalAvailable: signalAvailable), at: time)
    }

    func clearStream() {
        stream.removeAll()
    }

    private func line(
        fix: PositionFix?,
        error: Double?,
        millis: Double,
        heard: Int,
        signalAvailable: Bool
    ) -> (String, Line.Quality) {
        let number = "#\(scanCount)"
        guard signalAvailable else {
            return ("\(number)  scanner unavailable -> location lost", .lost)
        }
        guard let fix, let error else {
            return ("\(number)  heard \(heard) -> no known beacon, no fix", .noFix)
        }
        let near = fix.nearIDs.first.map { "near \($0)" } ?? "between beacons"
        let text = String(
            format: "%@  heard %ld -> fix (%.1f, %.1f) ±%.1f m -> %@ | error %.1f m | %.2f ms",
            number,
            heard,
            fix.point.x,
            fix.point.y,
            fix.uncertaintyCells * metersPerCell,
            near,
            error,
            millis
        )
        let quality: Line.Quality = error < 1.0 ? .good : (error < 2.0 ? .fair : .poor)
        return (text, quality)
    }

    private func append(_ item: (String, Line.Quality), at time: Date) {
        stream.append(Line(id: nextLineID, time: time, text: item.0, quality: item.1))
        nextLineID += 1
        if stream.count > Self.streamCapacity {
            stream.removeFirst(stream.count - Self.streamCapacity)
        }
    }
}
