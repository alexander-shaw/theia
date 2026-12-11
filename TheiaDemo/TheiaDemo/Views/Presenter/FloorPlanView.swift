import SwiftUI

/// Draws the building, beacons, route, the true person and Theia's estimated location.
/// Pure view: everything it shows is passed in. Markers differ by shape, not only color (NFR-02):
/// person = filled circle, estimate = ring, pillar = square.
struct FloorPlanView: View {
    let building: Building
    let person: GridPoint?
    let estimated: GridPoint?
    let route: [GridPoint]
    let activeBeaconIDs: Set<String>
    /// The part of the grid to draw (one floor). nil draws the whole grid.
    var viewport: GridRect? = nil

    private var view: GridRect {
        viewport ?? GridRect(x: 0, y: 0, width: building.width, height: building.height)
    }

    private static let personColor = Color(red: 0.0, green: 0.4, blue: 0.4)
    private static let estimateColor = Color.orange
    private static let routeColor = Color(red: 0.12, green: 0.42, blue: 0.95)
    private static let wallColor = Color(red: 0.16, green: 0.22, blue: 0.27)
    private static let doorColor = Color(red: 0.85, green: 0.55, blue: 0.15)

    var body: some View {
        Canvas { context, size in
            draw(&context, size: size)
        }
        .aspectRatio(CGFloat(view.width) / CGFloat(max(1, view.height)), contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel(accessibilitySummary)
    }

    private var accessibilitySummary: String {
        let personText = person.map { "Person at \($0.x), \($0.y)." } ?? "Person not placed."
        let estimateText = estimated.map { "Theia estimate: \($0.x), \($0.y)." } ?? "Theia estimate: unknown."
        return "Floor plan. \(personText) \(estimateText)"
    }

    private func areaColor(_ kind: Area.Kind) -> Color {
        switch kind {
        case .hallway: return Color(red: 0.86, green: 0.88, blue: 0.9)
        case .room: return Color.white
        case .door: return Color(red: 0.86, green: 0.88, blue: 0.9)
        case .lobby: return Color(red: 0.8, green: 0.85, blue: 0.88)
        }
    }

    private func draw(_ context: inout GraphicsContext, size: CGSize) {
        let view = self.view
        guard view.width > 0, view.height > 0 else { return }
        let cell = min(size.width / CGFloat(view.width), size.height / CGFloat(view.height))
        // Grid coordinates are absolute; the origin is shifted so the viewport fills the canvas.
        let originX = (size.width - cell * CGFloat(view.width)) / 2 - CGFloat(view.x) * cell
        let originY = (size.height - cell * CGFloat(view.height)) / 2 - CGFloat(view.y) * cell

        func rect(_ r: GridRect) -> CGRect {
            CGRect(
                x: originX + CGFloat(r.x) * cell,
                y: originY + CGFloat(r.y) * cell,
                width: CGFloat(r.width) * cell,
                height: CGFloat(r.height) * cell
            )
        }
        func center(_ p: GridPoint) -> CGPoint {
            CGPoint(
                x: originX + (CGFloat(p.x) + 0.5) * cell,
                y: originY + (CGFloat(p.y) + 0.5) * cell
            )
        }

        // Building outline.
        let outline = rect(view)
        // Other floors share the grid; draw only this one.
        context.clip(to: Path(outline))
        context.fill(
            Path(roundedRect: outline, cornerRadius: cell * 0.4),
            with: .color(Color(red: 0.95, green: 0.97, blue: 0.98))
        )
        // Blueprint-style dot grid: one dot per walkable cell corner.
        var grid = Path()
        let dot = max(0.6, cell * 0.05)
        for gx in view.x...(view.x + view.width) {
            for gy in view.y...(view.y + view.height) {
                let p = CGPoint(x: originX + CGFloat(gx) * cell, y: originY + CGFloat(gy) * cell)
                grid.addEllipse(in: CGRect(x: p.x - dot, y: p.y - dot, width: dot * 2, height: dot * 2))
            }
        }
        context.fill(grid, with: .color(Color(red: 0.6, green: 0.7, blue: 0.78).opacity(0.5)))

        // Areas: corridors first, then rooms with walls, then doors as openings in the walls.
        for area in building.areas where area.kind != .room && area.kind != .door {
            context.fill(Path(rect(area.rect)), with: .color(areaColor(area.kind)))
        }
        for area in building.areas where area.kind == .room {
            let r = rect(area.rect)
            let shape = Path(roundedRect: r, cornerRadius: cell * 0.25)
            context.fill(shape, with: .color(areaColor(area.kind)))
            context.stroke(shape, with: .color(Self.wallColor), lineWidth: max(1.5, cell * 0.12))
        }
        for area in building.areas where area.kind == .door {
            let r = rect(area.rect).insetBy(dx: -cell * 0.08, dy: -cell * 0.08)
            context.fill(Path(r), with: .color(areaColor(area.kind)))
            context.fill(
                Path(roundedRect: rect(area.rect).insetBy(dx: cell * 0.15, dy: cell * 0.15), cornerRadius: cell * 0.1),
                with: .color(Self.doorColor)
            )
        }

        // Beacons with range rings.
        for beacon in building.beacons {
            let c = center(beacon.point)
            let active = activeBeaconIDs.contains(beacon.id)
            let ringRadius = (CGFloat(beacon.radius) + 0.5) * cell
            let ring = Path(ellipseIn: CGRect(
                x: c.x - ringRadius, y: c.y - ringRadius, width: ringRadius * 2, height: ringRadius * 2
            ))
            context.fill(ring, with: .color(Color.purple.opacity(active ? 0.3 : 0.08)))
            context.stroke(ring, with: .color(Color.purple.opacity(active ? 0.8 : 0.3)), lineWidth: active ? 2 : 1)
            let dot = cell * 0.2
            let dotPath = Path(ellipseIn: CGRect(x: c.x - dot, y: c.y - dot, width: dot * 2, height: dot * 2))
            context.fill(dotPath, with: .color(Color.purple.opacity(active ? 1.0 : 0.6)))
        }

        // Obstacles.
        for obstacle in building.obstacles {
            let c = center(obstacle.point)
            let half = cell * 0.45
            let square = CGRect(x: c.x - half, y: c.y - half, width: half * 2, height: half * 2)
            context.fill(Path(square), with: .color(Color(white: 0.2)))
            context.draw(
                Text("P").font(.system(size: max(8, cell * 0.6), weight: .bold)).foregroundColor(.white),
                at: c
            )
        }

        // Destination labels on white pills, drawn above beacons and walls so they stay readable.
        // Rooms: near the top of the room, clear of the beacon in its middle. Entrance: beside the lobby,
        // clear of the person who starts there. Others (elevators, stairs): just above the spot.
        let labelFont = Font.system(size: max(8, cell * 0.5), weight: .semibold)
        for location in building.destinations {
            let room = building.areas.first {
                $0.kind == .room && $0.rect.contains(location.point)
            }
            let point: CGPoint
            let anchor: UnitPoint
            if let room {
                let r = rect(room.rect)
                point = CGPoint(x: r.midX, y: r.minY + cell * 0.6)
                anchor = .top
            } else if location.kind == .entrance,
                      let lobby = building.areas.first(where: { $0.kind == .lobby && $0.rect.contains(location.point) }) {
                let r = rect(lobby.rect)
                point = CGPoint(x: r.maxX + cell * 0.3, y: r.midY)
                anchor = .leading
            } else {
                let c = center(location.point)
                let top = c.y - cell * 0.75
                if location.point.x - view.x < view.width / 4 {
                    point = CGPoint(x: c.x - cell * 0.5, y: top)
                    anchor = .bottomLeading
                } else if location.point.x - view.x > view.width * 3 / 4 {
                    point = CGPoint(x: c.x + cell * 0.5, y: top)
                    anchor = .bottomTrailing
                } else {
                    point = CGPoint(x: c.x, y: top)
                    anchor = .bottom
                }
            }
            let text = context.resolve(Text(location.name).font(labelFont).foregroundColor(Self.wallColor))
            let textSize = text.measure(in: CGSize(width: size.width, height: size.height))
            let pad = max(2, cell * 0.15)
            let box = CGRect(
                x: point.x - (textSize.width + pad * 2) * anchor.x,
                y: point.y - (textSize.height + pad) * anchor.y,
                width: textSize.width + pad * 2,
                height: textSize.height + pad
            )
            context.fill(
                Path(roundedRect: box, cornerRadius: box.height / 2),
                with: .color(Color.white.opacity(0.92))
            )
            context.draw(text, at: CGPoint(x: box.midX, y: box.midY), anchor: .center)
        }

        // Route, starting from the person when known.
        var cells: [GridPoint] = []
        if let person, !route.isEmpty { cells.append(person) }
        cells.append(contentsOf: route)
        let points = cells.map { center($0) }
        if points.count > 1 {
            var path = Path()
            path.move(to: points[0])
            for index in 1..<cells.count {
                // An elevator or stairs ride jumps to another floor: lift the pen.
                if cells[index].manhattan(to: cells[index - 1]) > 1 {
                    path.move(to: points[index])
                } else {
                    path.addLine(to: points[index])
                }
            }
            // Soft glow under a solid line.
            context.stroke(
                path,
                with: .color(Self.routeColor.opacity(0.22)),
                style: StrokeStyle(lineWidth: max(8, cell * 0.7), lineCap: .round, lineJoin: .round)
            )
            context.stroke(
                path,
                with: .color(Self.routeColor),
                style: StrokeStyle(lineWidth: max(3, cell * 0.24), lineCap: .round, lineJoin: .round)
            )
            // Destination pin at the end of the route.
            if let end = points.last {
                let r = max(6, cell * 0.55)
                let head = CGRect(x: end.x - r, y: end.y - r * 2.6, width: r * 2, height: r * 2)
                var pin = Path()
                pin.move(to: end)
                pin.addLine(to: CGPoint(x: head.midX - r * 0.75, y: head.midY + r * 0.6))
                pin.addLine(to: CGPoint(x: head.midX + r * 0.75, y: head.midY + r * 0.6))
                pin.closeSubpath()
                pin.addEllipse(in: head)
                context.fill(pin, with: .color(Self.routeColor))
                let inner = head.insetBy(dx: r * 0.45, dy: r * 0.45)
                context.fill(Path(ellipseIn: inner), with: .color(.white))
            }
        }

        // Theia's estimate: hollow ring.
        if let estimated {
            let c = center(estimated)
            let radius = cell * 0.55
            let ring = Path(ellipseIn: CGRect(x: c.x - radius, y: c.y - radius, width: radius * 2, height: radius * 2))
            context.stroke(ring, with: .color(Self.estimateColor), lineWidth: max(2.5, cell * 0.15))
        }

        // True person: solid circle.
        if let person {
            let c = center(person)
            let halo = cell * 0.8
            context.fill(
                Path(ellipseIn: CGRect(x: c.x - halo, y: c.y - halo, width: halo * 2, height: halo * 2)),
                with: .color(Self.personColor.opacity(0.18))
            )
            let radius = cell * 0.4
            let dot = Path(ellipseIn: CGRect(x: c.x - radius, y: c.y - radius, width: radius * 2, height: radius * 2))
            context.fill(dot, with: .color(Self.personColor))
            context.stroke(dot, with: .color(.white), lineWidth: max(1.5, cell * 0.1))
        }
    }
}

/// Key for the floor plan symbols. Each symbol has a distinct shape so color is not the only cue.
struct FloorPlanLegend: View {
    var body: some View {
        HStack(spacing: 10) {
            item(Circle().fill(Color(red: 0.0, green: 0.4, blue: 0.4)).frame(width: 12, height: 12), "Person")
            item(Circle().stroke(Color.orange, lineWidth: 2.5).frame(width: 12, height: 12), "Theia estimate")
            item(Circle().stroke(Color.purple, lineWidth: 1.5).frame(width: 12, height: 12), "Beacon")
            item(Rectangle().fill(Color(white: 0.2)).frame(width: 12, height: 12), "Pillar")
            item(Capsule().fill(Color(red: 0.12, green: 0.42, blue: 0.95)).frame(width: 16, height: 4), "Route")
            item(RoundedRectangle(cornerRadius: 2).fill(Color(red: 0.85, green: 0.55, blue: 0.15)).frame(width: 12, height: 12), "Door")
        }
        .font(.caption)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Legend: filled circle is the person, orange ring is Theia's estimate, purple ring is a beacon, square is the pillar, blue line is the route, amber square is a door")
    }

    private func item<S: View>(_ symbol: S, _ text: String) -> some View {
        HStack(spacing: 4) {
            symbol
            Text(text)
        }
    }
}
