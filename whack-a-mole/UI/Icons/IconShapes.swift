import SwiftUI

nonisolated enum IconGeometry {
    /// Alternating outer and inner points of a star, starting at the top.
    static func starVertices(in rect: CGRect, points: Int, innerRatio: CGFloat) -> [CGPoint] {
        guard points >= 3 else { return [] }
        let centre = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        let inner = outer * innerRatio
        return (0..<(points * 2)).map { index in
            let radius = index.isMultiple(of: 2) ? outer : inner
            let angle = -Double.pi / 2 + Double(index) * Double.pi / Double(points)
            return CGPoint(x: centre.x + cos(angle) * radius, y: centre.y + sin(angle) * radius)
        }
    }

    /// Outline of a cog: each tooth is a flat-topped trapezoid between two radii.
    static func gearVertices(in rect: CGRect, teeth: Int, toothDepth: CGFloat) -> [CGPoint] {
        guard teeth >= 3 else { return [] }
        let centre = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        let root = outer * (1 - toothDepth)
        let step = 2 * Double.pi / Double(teeth)
        var vertices: [CGPoint] = []
        for tooth in 0..<teeth {
            let start = Double(tooth) * step - Double.pi / 2
            let angles: [(Double, CGFloat)] = [
                (start, root), (start + step * 0.15, outer), (start + step * 0.45, outer), (start + step * 0.6, root),
            ]
            for (angle, radius) in angles {
                vertices.append(CGPoint(x: centre.x + cos(angle) * radius, y: centre.y + sin(angle) * radius))
            }
        }
        return vertices
    }

    static func polygon(_ vertices: [CGPoint]) -> Path {
        var path = Path()
        guard let first = vertices.first else { return path }
        path.move(to: first)
        vertices.dropFirst().forEach { path.addLine(to: $0) }
        path.closeSubpath()
        return path
    }
}

struct StarShape: Shape {
    var points = 5
    var innerRatio: CGFloat = 0.48

    func path(in rect: CGRect) -> Path {
        IconGeometry.polygon(IconGeometry.starVertices(in: rect, points: points, innerRatio: innerRatio))
    }
}

/// Two lobes of radius 0.22w centred at 0.28w and 0.72w meet exactly at the
/// middle, so the cleft has no overlapping spike.
struct HeartShape: Shape {
    func path(in rect: CGRect) -> Path {
        let width = rect.width
        let height = rect.height
        let lobeRadius = width * 0.22
        let lobeY = rect.minY + height * 0.3
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY + height * 0.94))
        path.addCurve(
            to: CGPoint(x: rect.minX + width * 0.06, y: lobeY),
            control1: CGPoint(x: rect.minX + width * 0.3, y: rect.minY + height * 0.75),
            control2: CGPoint(x: rect.minX + width * 0.04, y: rect.minY + height * 0.55)
        )
        path.addArc(
            center: CGPoint(x: rect.minX + width * 0.28, y: lobeY),
            radius: lobeRadius,
            startAngle: .degrees(180),
            endAngle: .degrees(0),
            clockwise: false
        )
        path.addArc(
            center: CGPoint(x: rect.minX + width * 0.72, y: lobeY),
            radius: lobeRadius,
            startAngle: .degrees(180),
            endAngle: .degrees(0),
            clockwise: false
        )
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.minY + height * 0.94),
            control1: CGPoint(x: rect.minX + width * 0.96, y: rect.minY + height * 0.55),
            control2: CGPoint(x: rect.minX + width * 0.7, y: rect.minY + height * 0.75)
        )
        path.closeSubpath()
        return path
    }
}

struct GearShape: Shape {
    var teeth = 8

    func path(in rect: CGRect) -> Path {
        var path = IconGeometry.polygon(IconGeometry.gearVertices(in: rect, teeth: teeth, toothDepth: 0.22))
        let hole = rect.insetBy(dx: rect.width * 0.33, dy: rect.height * 0.33)
        path.addEllipse(in: hole)
        return path
    }
}

struct PauseShape: Shape {
    func path(in rect: CGRect) -> Path {
        let barWidth = rect.width * 0.3
        var path = Path()
        path.addRoundedRect(
            in: CGRect(x: rect.minX + rect.width * 0.12, y: rect.minY + rect.height * 0.1, width: barWidth, height: rect.height * 0.8),
            cornerSize: CGSize(width: barWidth * 0.35, height: barWidth * 0.35)
        )
        path.addRoundedRect(
            in: CGRect(x: rect.maxX - rect.width * 0.12 - barWidth, y: rect.minY + rect.height * 0.1, width: barWidth, height: rect.height * 0.8),
            cornerSize: CGSize(width: barWidth * 0.35, height: barWidth * 0.35)
        )
        return path
    }
}

struct SpeakerShape: Shape {
    func path(in rect: CGRect) -> Path {
        let width = rect.width
        let height = rect.height
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + width * 0.05, y: rect.minY + height * 0.36))
        path.addLine(to: CGPoint(x: rect.minX + width * 0.25, y: rect.minY + height * 0.36))
        path.addLine(to: CGPoint(x: rect.minX + width * 0.5, y: rect.minY + height * 0.12))
        path.addLine(to: CGPoint(x: rect.minX + width * 0.5, y: rect.minY + height * 0.88))
        path.addLine(to: CGPoint(x: rect.minX + width * 0.25, y: rect.minY + height * 0.64))
        path.addLine(to: CGPoint(x: rect.minX + width * 0.05, y: rect.minY + height * 0.64))
        path.closeSubpath()
        return path
    }
}

struct SoundWavesShape: Shape {
    func path(in rect: CGRect) -> Path {
        var arcs = Path()
        let centre = CGPoint(x: rect.minX + rect.width * 0.5, y: rect.midY)
        for radius in [rect.width * 0.2, rect.width * 0.38] {
            arcs.move(to: CGPoint(x: centre.x + cos(-0.7) * radius, y: centre.y + sin(-0.7) * radius))
            arcs.addArc(center: centre, radius: radius, startAngle: .radians(-0.7), endAngle: .radians(0.7), clockwise: false)
        }
        return arcs.strokedPath(StrokeStyle(lineWidth: rect.width * 0.09, lineCap: .round))
    }
}

struct MusicNoteShape: Shape {
    func path(in rect: CGRect) -> Path {
        let width = rect.width
        let height = rect.height
        var path = Path()
        path.addEllipse(in: CGRect(x: rect.minX + width * 0.08, y: rect.minY + height * 0.62, width: width * 0.42, height: height * 0.32))
        path.addRect(CGRect(x: rect.minX + width * 0.38, y: rect.minY + height * 0.1, width: width * 0.12, height: height * 0.68))
        path.move(to: CGPoint(x: rect.minX + width * 0.5, y: rect.minY + height * 0.1))
        path.addCurve(
            to: CGPoint(x: rect.minX + width * 0.85, y: rect.minY + height * 0.5),
            control1: CGPoint(x: rect.minX + width * 0.7, y: rect.minY + height * 0.15),
            control2: CGPoint(x: rect.minX + width * 0.95, y: rect.minY + height * 0.3)
        )
        path.addCurve(
            to: CGPoint(x: rect.minX + width * 0.5, y: rect.minY + height * 0.3),
            control1: CGPoint(x: rect.minX + width * 0.75, y: rect.minY + height * 0.35),
            control2: CGPoint(x: rect.minX + width * 0.6, y: rect.minY + height * 0.3)
        )
        path.closeSubpath()
        return path
    }
}

struct CrossShape: Shape {
    func path(in rect: CGRect) -> Path {
        var lines = Path()
        lines.move(to: CGPoint(x: rect.minX, y: rect.minY))
        lines.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        lines.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        lines.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        return lines.strokedPath(StrokeStyle(lineWidth: rect.width * 0.32, lineCap: .round))
    }
}

struct PadlockBodyShape: Shape {
    func path(in rect: CGRect) -> Path {
        Path(roundedRect: CGRect(x: rect.minX + rect.width * 0.14, y: rect.minY + rect.height * 0.44, width: rect.width * 0.72, height: rect.height * 0.5), cornerRadius: rect.width * 0.12)
    }
}

struct PadlockShackleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let radius = rect.width * 0.22
        let centre = CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.08 + radius)
        path.move(to: CGPoint(x: centre.x - radius, y: rect.minY + rect.height * 0.5))
        path.addLine(to: CGPoint(x: centre.x - radius, y: centre.y))
        path.addArc(center: centre, radius: radius, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        path.addLine(to: CGPoint(x: centre.x + radius, y: rect.minY + rect.height * 0.5))
        return path
    }
}

/// A trophy: a bowl on a stem and a stepped base.
struct TrophyCupShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + w * 0.24, y: rect.minY + h * 0.12))
        path.addLine(to: CGPoint(x: rect.maxX - w * 0.24, y: rect.minY + h * 0.12))
        path.addQuadCurve(to: CGPoint(x: rect.midX + w * 0.06, y: rect.minY + h * 0.6), control: CGPoint(x: rect.maxX - w * 0.22, y: rect.minY + h * 0.55))
        path.addLine(to: CGPoint(x: rect.midX + w * 0.06, y: rect.minY + h * 0.72))
        path.addLine(to: CGPoint(x: rect.midX + w * 0.2, y: rect.minY + h * 0.78))
        path.addLine(to: CGPoint(x: rect.midX + w * 0.2, y: rect.minY + h * 0.9))
        path.addLine(to: CGPoint(x: rect.midX - w * 0.2, y: rect.minY + h * 0.9))
        path.addLine(to: CGPoint(x: rect.midX - w * 0.2, y: rect.minY + h * 0.78))
        path.addLine(to: CGPoint(x: rect.midX - w * 0.06, y: rect.minY + h * 0.72))
        path.addLine(to: CGPoint(x: rect.midX - w * 0.06, y: rect.minY + h * 0.6))
        path.addQuadCurve(to: CGPoint(x: rect.minX + w * 0.24, y: rect.minY + h * 0.12), control: CGPoint(x: rect.minX + w * 0.22, y: rect.minY + h * 0.55))
        path.closeSubpath()
        return path
    }
}

/// The two loop handles either side of the trophy's bowl.
struct TrophyHandlesShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var path = Path()
        for side in [-1.0, 1.0] {
            let x = rect.midX + side * w * 0.3
            path.addEllipse(in: CGRect(x: x - w * 0.11, y: rect.minY + h * 0.18, width: w * 0.22, height: h * 0.22))
        }
        return path.strokedPath(StrokeStyle(lineWidth: w * 0.06))
    }
}

/// A shopping bag, a little wider at the bottom.
struct ShoppingBagShape: Shape {
    func path(in rect: CGRect) -> Path {
        IconGeometry.polygon([
            CGPoint(x: rect.minX + rect.width * 0.2, y: rect.minY + rect.height * 0.36),
            CGPoint(x: rect.maxX - rect.width * 0.2, y: rect.minY + rect.height * 0.36),
            CGPoint(x: rect.maxX - rect.width * 0.1, y: rect.maxY - rect.height * 0.06),
            CGPoint(x: rect.minX + rect.width * 0.1, y: rect.maxY - rect.height * 0.06),
        ])
    }
}

/// A chunky left-pointing arrow.
struct BackArrowShape: Shape {
    func path(in rect: CGRect) -> Path {
        IconGeometry.polygon([
            CGPoint(x: rect.minX + rect.width * 0.06, y: rect.midY),
            CGPoint(x: rect.minX + rect.width * 0.5, y: rect.minY + rect.height * 0.12),
            CGPoint(x: rect.minX + rect.width * 0.5, y: rect.minY + rect.height * 0.34),
            CGPoint(x: rect.maxX - rect.width * 0.08, y: rect.minY + rect.height * 0.34),
            CGPoint(x: rect.maxX - rect.width * 0.08, y: rect.maxY - rect.height * 0.34),
            CGPoint(x: rect.minX + rect.width * 0.5, y: rect.maxY - rect.height * 0.34),
            CGPoint(x: rect.minX + rect.width * 0.5, y: rect.maxY - rect.height * 0.12),
        ])
    }
}
