import SwiftUI

/// Presenter dashboard for Theia's live signal processing: signal strengths, the computed fix,
/// how far it is from the true position, processing time, and a streaming log of every scan.
/// It observes only the signal monitor, so its five updates a second do not redraw anything else.
struct SignalDashboardView: View {
    @ObservedObject var monitor: SignalMonitor

    private static let timeFormat: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss.S"
        return f
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Live signal processing")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text("Simulated radio")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.orange)
            }
            stats
            Text("Pipeline: signal strength -> Kalman filter -> distance -> trilateration -> radio map matching -> nearest beacon")
                .font(.caption2)
                .foregroundStyle(.secondary)
            beacons
            Divider()
            stream
        }
        .padding(12)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(white: 0.85), lineWidth: 1))
    }

    // MARK: Numbers

    private var stats: some View {
        HStack(spacing: 8) {
            StatTile(title: "Error", value: monitor.errorMeters.map { String(format: "%.1f m", $0) } ?? "–",
                     tint: errorTint)
            StatTile(title: "Uncertainty", value: monitor.fix.map {
                String(format: "±%.1f m", $0.uncertaintyCells * monitor.metersPerCell)
            } ?? "–")
            StatTile(title: "Fixes / s", value: String(format: "%.1f", monitor.fixesPerSecond))
            StatTile(title: "Compute", value: String(format: "%.2f ms", monitor.processingMillis))
            StatTile(title: "Scans", value: "\(monitor.scanCount)")
        }
    }

    private var errorTint: Color {
        guard let error = monitor.errorMeters else { return .secondary }
        return error < 1 ? .green : (error < 2 ? .orange : .red)
    }

    // MARK: Signal strengths

    @ViewBuilder
    private var beacons: some View {
        if !monitor.signalAvailable {
            Label("Scanner unavailable: signal loss simulated", systemImage: "antenna.radiowaves.left.and.right.slash")
                .foregroundStyle(.red)
                .font(.callout.weight(.semibold))
        } else if let fix = monitor.fix {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(fix.beacons.prefix(6)), id: \.beaconID) { beacon in
                    RSSIBarRow(
                        beacon: beacon,
                        near: fix.nearIDs.contains(beacon.beaconID),
                        metersPerCell: monitor.metersPerCell
                    )
                }
                if !fix.unknownIDs.isEmpty {
                    Text("Ignored unknown: \(fix.unknownIDs.joined(separator: ", "))")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.red)
                }
                if let truth = monitor.truth {
                    Text(String(format: "Theia's fix (%.1f, %.1f), map cell (%ld, %ld). True position (%ld, %ld), presenter only.",
                                fix.point.x, fix.point.y, fix.cell.x, fix.cell.y, truth.x, truth.y))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        } else {
            Text("No known beacon heard")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: Stream

    private var stream: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Processing stream").font(.subheadline.weight(.semibold))
            ForEach(monitor.stream.suffix(10)) { line in
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(Self.timeFormat.string(from: line.time))
                        .foregroundStyle(.secondary)
                    Text(line.text)
                        .foregroundStyle(color(for: line.quality))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .font(.system(size: 11, design: .monospaced))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Processing stream, \(monitor.scanCount) scans")
    }

    private func color(for quality: SignalMonitor.Line.Quality) -> Color {
        switch quality {
        case .good: return Color(red: 0.0, green: 0.5, blue: 0.2)
        case .fair: return .orange
        case .poor, .lost: return .red
        case .noFix: return .secondary
        }
    }
}

/// One number on the dashboard.
struct StatTile: View {
    let title: String
    let value: String
    var tint: Color = .primary

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption2).foregroundStyle(.secondary)
            Text(value)
                .font(.callout.weight(.bold).monospacedDigit())
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(6)
        .background(Color(white: 0.95))
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .accessibilityElement(children: .combine)
    }
}

/// A beacon's raw and filtered signal strength as a bar, with the distance Theia derives from it.
struct RSSIBarRow: View {
    let beacon: FilteredBeacon
    let near: Bool
    let metersPerCell: Double

    /// Bar scale in dBm.
    static let weakest = -95.0
    static let strongest = -35.0

    private func fraction(_ rssi: Double) -> CGFloat {
        CGFloat(min(1, max(0, (rssi - Self.weakest) / (Self.strongest - Self.weakest))))
    }

    var body: some View {
        HStack(spacing: 8) {
            Text(beacon.beaconID)
                .font(.caption.weight(.bold).monospaced())
                .frame(width: 34, alignment: .leading)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(white: 0.9))
                    Capsule()
                        .fill(near ? Color.purple : Color.purple.opacity(0.45))
                        .frame(width: geo.size.width * fraction(beacon.rssi))
                    // Raw reading before filtering: a thin black tick.
                    Rectangle()
                        .fill(Color.black)
                        .frame(width: 2)
                        .offset(x: max(0, geo.size.width * fraction(beacon.rawRSSI) - 1))
                }
            }
            .frame(height: 10)
            Text(String(format: "%4.0f dBm", beacon.rssi))
                .font(.caption.monospacedDigit())
                .frame(width: 62, alignment: .trailing)
            Text(String(format: "%.1f m", beacon.distanceCells * metersPerCell))
                .font(.caption.monospacedDigit())
                .frame(width: 44, alignment: .trailing)
            Text(near ? "NEAR" : "")
                .font(.caption2.weight(.heavy))
                .foregroundStyle(.purple)
                .frame(width: 34, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(format: "%@, %.0f dBm, about %.1f meters%@", beacon.beaconID, beacon.rssi,
                                   beacon.distanceCells * metersPerCell, near ? ", near" : ""))
    }
}

/// Drawn on top of the floor plan: Theia's computed fix with its uncertainty circle, the estimated range
/// to each heard beacon (the circles trilateration intersects) and the error to the true position.
struct SignalOverlayView: View {
    @ObservedObject var monitor: SignalMonitor
    let building: Building
    /// The floor being drawn (same as the floor plan's). nil draws the whole grid.
    var viewport: GridRect? = nil

    private var view: GridRect {
        viewport ?? GridRect(x: 0, y: 0, width: building.width, height: building.height)
    }

    var body: some View {
        Canvas { context, size in
            draw(&context, size: size)
        }
        .aspectRatio(CGFloat(view.width) / CGFloat(max(1, view.height)), contentMode: .fit)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func draw(_ context: inout GraphicsContext, size: CGSize) {
        let view = self.view
        guard view.width > 0, view.height > 0, let fix = monitor.fix else { return }
        // Same geometry as FloorPlanView.
        let cell = min(size.width / CGFloat(view.width), size.height / CGFloat(view.height))
        let originX = (size.width - cell * CGFloat(view.width)) / 2 - CGFloat(view.x) * cell
        let originY = (size.height - cell * CGFloat(view.height)) / 2 - CGFloat(view.y) * cell
        context.clip(to: Path(CGRect(
            x: originX + CGFloat(view.x) * cell,
            y: originY + CGFloat(view.y) * cell,
            width: CGFloat(view.width) * cell,
            height: CGFloat(view.height) * cell
        )))
        func point(_ x: Double, _ y: Double) -> CGPoint {
            CGPoint(x: originX + (CGFloat(x) + 0.5) * cell, y: originY + (CGFloat(y) + 0.5) * cell)
        }
        let fixPoint = point(fix.point.x, fix.point.y)

        // Range circles for the three strongest beacons, and a line to each heard beacon.
        for (index, item) in fix.beacons.prefix(6).enumerated() {
            guard let beacon = building.beacons.first(where: { $0.id == item.beaconID }) else { continue }
            let c = point(Double(beacon.point.x), Double(beacon.point.y))
            var line = Path()
            line.move(to: fixPoint)
            line.addLine(to: c)
            context.stroke(line, with: .color(Color.purple.opacity(0.35)), lineWidth: 1)
            if index < 3 {
                let r = CGFloat(item.distanceCells) * cell
                let circle = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
                context.stroke(circle, with: .color(Color.purple.opacity(0.5)),
                               style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            }
        }

        // Error to the true position (presenter only).
        if let truth = monitor.truth {
            var error = Path()
            error.move(to: fixPoint)
            error.addLine(to: point(Double(truth.x), Double(truth.y)))
            context.stroke(error, with: .color(.red), style: StrokeStyle(lineWidth: 1.5, dash: [2, 2]))
        }

        // Uncertainty circle and the fix itself (a cross, so it differs from the person by shape).
        // Capped at 3 cells: right after launch the filter is still settling and the raw uncertainty
        // would cover half the floor. The dashboard still shows the true number.
        let u = min(max(CGFloat(fix.uncertaintyCells) * cell, cell * 0.3), cell * 3)
        let area = Path(ellipseIn: CGRect(x: fixPoint.x - u, y: fixPoint.y - u, width: u * 2, height: u * 2))
        context.fill(area, with: .color(Color.orange.opacity(0.18)))
        context.stroke(area, with: .color(Color.orange.opacity(0.7)), lineWidth: 1)
        let arm = cell * 0.4
        var cross = Path()
        cross.move(to: CGPoint(x: fixPoint.x - arm, y: fixPoint.y))
        cross.addLine(to: CGPoint(x: fixPoint.x + arm, y: fixPoint.y))
        cross.move(to: CGPoint(x: fixPoint.x, y: fixPoint.y - arm))
        cross.addLine(to: CGPoint(x: fixPoint.x, y: fixPoint.y + arm))
        context.stroke(cross, with: .color(Color(red: 0.8, green: 0.35, blue: 0.0)), lineWidth: 2.5)
    }
}
