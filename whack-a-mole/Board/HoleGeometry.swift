import SwiftUI

/// The shape of a hole within its frame: an elliptical dirt mound with a dark
/// opening, and the "lip" (the front band of dirt below the opening's middle)
/// that's drawn over the occupant so it appears to stand inside the hole.
nonisolated enum HoleGeometry {
    static let aspectRatio: CGFloat = 261.0 / 107.0

    static func opening(in rect: CGRect) -> CGRect {
        CGRect(
            x: rect.minX + rect.width * 0.14,
            y: rect.minY + rect.height * 0.12,
            width: rect.width * 0.72,
            height: rect.height * 0.56
        )
    }

    /// Angle 0 is the right-hand edge; angles increase clockwise on screen, so
    /// π/2 is the bottom of the ellipse.
    static func point(onEllipse rect: CGRect, angle: Double) -> CGPoint {
        CGPoint(x: rect.midX + cos(angle) * rect.width / 2, y: rect.midY + sin(angle) * rect.height / 2)
    }

    /// The lip as a closed polygon: along the mound's lower edge from left to
    /// right, then back along the opening's lower edge from right to left.
    static func lipPolygon(in rect: CGRect, samples: Int = 24) -> [CGPoint] {
        guard samples > 0, rect.height > 0 else { return [] }
        let opening = opening(in: rect)
        let verticalOffset = min(max((opening.midY - rect.midY) / (rect.height / 2), -1), 1)
        let rightAngle = asin(verticalOffset)
        let leftAngle = Double.pi - rightAngle

        let moundEdge = (0...samples).map { step in
            let progress = Double(step) / Double(samples)
            return point(onEllipse: rect, angle: leftAngle - progress * (leftAngle - rightAngle))
        }
        let openingEdge = (0...samples).map { step in
            point(onEllipse: opening, angle: Double(step) / Double(samples) * .pi)
        }
        return moundEdge + openingEdge
    }

    static func polygonPath(_ points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        points.dropFirst().forEach { path.addLine(to: $0) }
        path.closeSubpath()
        return path
    }
}

/// Offsets and sizes (as fractions of the puff's frame) of the blobs that make
/// up a dirt puff: a low, wide cloud that's heavier in the middle.
nonisolated enum DirtPuffLayout {
    struct Blob: Equatable {
        let x: CGFloat
        let y: CGFloat
        let diameter: CGFloat
    }

    static let blobs: [Blob] = [
        Blob(x: 0.18, y: 0.62, diameter: 0.26),
        Blob(x: 0.34, y: 0.45, diameter: 0.34),
        Blob(x: 0.52, y: 0.38, diameter: 0.4),
        Blob(x: 0.7, y: 0.47, diameter: 0.32),
        Blob(x: 0.84, y: 0.63, diameter: 0.24),
    ]
}
