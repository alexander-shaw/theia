import Foundation

/// A continuous position in cell units. Cell centers have integer coordinates.
struct PlanePoint: Equatable {
    var x: Double
    var y: Double
}

enum Trilateration {
    /// Least-squares position from distances to known anchor points.
    /// With fewer than three anchors the weighted centroid is returned.
    static func solve(_ anchors: [(point: PlanePoint, distance: Double)]) -> (point: PlanePoint, rmsError: Double)? {
        guard !anchors.isEmpty else { return nil }

        var weightSum = 0.0
        var sumX = 0.0
        var sumY = 0.0
        for anchor in anchors {
            let m = max(anchor.distance, 0.3)
            let w = 1.0 / (m * m)
            weightSum += w
            sumX += w * anchor.point.x
            sumY += w * anchor.point.y
        }
        var p = PlanePoint(x: sumX / weightSum, y: sumY / weightSum)

        if anchors.count >= 3 {
            let lambda = 1e-3
            for _ in 0..<15 {
                var a00 = 0.0
                var a01 = 0.0
                var a11 = 0.0
                var g0 = 0.0
                var g1 = 0.0
                for anchor in anchors {
                    let dx = p.x - anchor.point.x
                    let dy = p.y - anchor.point.y
                    let norm = (dx * dx + dy * dy).squareRoot()
                    if norm < 1e-6 { continue }
                    let m = max(anchor.distance, 0.5)
                    let w = 1.0 / (m * m)
                    let residual = norm - anchor.distance
                    let jx = dx / norm
                    let jy = dy / norm
                    a00 += w * jx * jx
                    a01 += w * jx * jy
                    a11 += w * jy * jy
                    g0 += w * jx * residual
                    g1 += w * jy * residual
                }
                a00 += lambda
                a11 += lambda
                let det = a00 * a11 - a01 * a01
                if abs(det) < 1e-12 { break }
                let deltaX = -(a11 * g0 - a01 * g1) / det
                let deltaY = -(a00 * g1 - a01 * g0) / det
                p.x += deltaX
                p.y += deltaY
                if (deltaX * deltaX + deltaY * deltaY).squareRoot() < 1e-4 { break }
            }
        }

        var squares = 0.0
        for anchor in anchors {
            let dx = p.x - anchor.point.x
            let dy = p.y - anchor.point.y
            let residual = (dx * dx + dy * dy).squareRoot() - anchor.distance
            squares += residual * residual
        }
        let rms = (squares / Double(anchors.count)).squareRoot()
        return (point: p, rmsError: rms)
    }
}
