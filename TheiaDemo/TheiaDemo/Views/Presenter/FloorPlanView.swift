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

    private static let personColor = Color(red: 0.0, green: 0.4, blue: 0.4)
    private static let estimateColor = Color.orange
    private static let routeColor = Color.blue

    var body: some View {
        Canvas { context, size in
            draw(&context, size: size)
        }
        .aspectRatio(CGFloat(building.width) / CGFloat(max(1, building.height)), contentMode: .fit)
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
        case .hallway: return Color(white: 0.85)
        case .room: return Color(red: 0.92, green: 0.96, blue: 1.0)
        case .door: return Color(white: 0.6)
        case .lobby: return Color(white: 0.8)
        }
    }

    private func draw(_ context: inout GraphicsContext, size: CGSize) {
        guard building.width > 0, building.height > 0 else { return }
        let cell = min(size.width / CGFloat(building.width), size.height / CGFloat(building.height))
        let originX = (size.width - cell * CGFloat(building.width)) / 2
        let originY = (size.height - cell * CGFloat(building.height)) / 2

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
        let outline = CGRect(
            x: originX,
            y: originY,
            width: cell * CGFloat(building.width),
            height: cell * CGFloat(building.height)
        )
        context.fill(Path(outline), with: .color(Color(white: 0.98)))
        context.stroke(Path(outline), with: .color(Color(white: 0.6)), lineWidth: 1)

        // Areas.
        for area in building.areas {
            let r = rect(area.rect)
            context.fill(Path(r), with: .color(areaColor(area.kind)))
            if area.kind == .room {
                context.stroke(Path(r), with: .color(Color(white: 0.2)), lineWidth: 1.5)
            }
        }

        // Destination labels, at the center of the matching room (or the lobby for the entrance).
        let labelFont = Font.system(size: max(8, cell * 0.45))
        for location in building.destinations {
            var matching: Area? = building.areas.first {
                $0.kind == .room && $0.id.replacingOccurrences(of: "_", with: "") == location.id
            }
            if matching == nil, location.kind == .entrance {
                matching = building.areas.first { $0.kind == .lobby }
            }
            let anchor: CGPoint
            if let matching {
                let r = rect(matching.rect)
                anchor = CGPoint(x: r.midX, y: r.midY)
            } else {
                anchor = center(location.point)
            }
            context.draw(
                Text(location.name).font(labelFont).foregroundColor(.black),
                at: anchor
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

        // Route, starting from the person when known.
        var points: [CGPoint] = []
        if let person, !route.isEmpty { points.append(center(person)) }
        points.append(contentsOf: route.map { center($0) })
        if points.count > 1 {
            var path = Path()
            path.move(to: points[0])
            for point in points.dropFirst() { path.addLine(to: point) }
            context.stroke(
                path,
                with: .color(Self.routeColor.opacity(0.85)),
                style: StrokeStyle(lineWidth: max(3, cell * 0.25), lineCap: .round, lineJoin: .round)
            )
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
            let radius = cell * 0.35
            let dot = Path(ellipseIn: CGRect(x: c.x - radius, y: c.y - radius, width: radius * 2, height: radius * 2))
            context.fill(dot, with: .color(Self.personColor))
            context.stroke(dot, with: .color(.white), lineWidth: 1.5)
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
            item(Capsule().fill(Color.blue).frame(width: 16, height: 4), "Route")
        }
        .font(.caption)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Legend: filled circle is the person, orange ring is Theia's estimate, purple ring is a beacon, square is the pillar, blue line is the route")
    }

    private func item<S: View>(_ symbol: S, _ text: String) -> some View {
        HStack(spacing: 4) {
            symbol
            Text(text)
        }
    }
}
