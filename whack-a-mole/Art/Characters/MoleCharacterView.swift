import SwiftUI

/// The mole drawn entirely from shapes in a unit square scaled to `size`.
/// The body runs off the bottom edge so the hole's front lip can hide it.
struct MoleCharacterView: View {
    var expression: MoleExpression = .idle
    var headgear: MoleHeadgear = .hardHat
    var isBlinking = false
    var coat: MoleCoat = .brown
    var hasSparkles = false
    var hasFrostBreath = false
    var size: CGFloat = 120

    private var line: CGFloat { max(1.5, size * 0.028) }

    var body: some View {
        ZStack {
            bodyShape
            belly
            cheeks
            eyes
            nose
            mouth
            headgearView
            if hasSparkles {
                SparklesView(size: size)
            }
            if hasFrostBreath {
                FrostBreathView(size: size)
            }
            if expression == .hit {
                HitStarsView(size: size)
                    .position(x: size * 0.5, y: size * 0.07)
            }
        }
        .frame(width: size, height: size)
    }

    // MARK: - Body

    private var bodyShape: some View {
        let shape = MoleBodyShape()
        return shape
            .fill(Color(coat.fur))
            .overlay {
                Ellipse()
                    .fill(Color(coat.fur.darkened(by: 0.2)))
                    .frame(width: size * 0.5, height: size * 0.9)
                    .offset(x: -size * 0.27, y: size * 0.18)
                    .clipShape(shape)
            }
            .overlay {
                Ellipse()
                    .fill(.white.opacity(0.22))
                    .frame(width: size * 0.12, height: size * 0.2)
                    .rotationEffect(.degrees(25))
                    .offset(x: size * 0.19, y: -size * 0.2)
            }
            .overlay { shape.stroke(Theme.outline, lineWidth: line) }
            // A zero radius skips the blur pass entirely; a clear shadow with a
            // radius still blurs every frame the mole animates.
            .shadow(color: hasSparkles ? Theme.gold.opacity(0.9) : .clear, radius: hasSparkles ? size * 0.09 : 0)
            .frame(width: size * 0.7, height: size * 1.0)
            .position(x: size * 0.5, y: size * 0.56)
    }

    private var belly: some View {
        Ellipse()
            .fill(Color(coat.belly))
            .frame(width: size * 0.42, height: size * 0.5)
            .position(x: size * 0.5, y: size * 0.8)
    }

    private var cheeks: some View {
        ForEach([-1.0, 1.0], id: \.self) { side in
            Ellipse()
                .fill(Theme.tentRed.opacity(0.3))
                .frame(width: size * 0.1, height: size * 0.06)
                .position(x: size * (0.5 + side * 0.19), y: size * 0.41)
        }
    }

    // MARK: - Face

    @ViewBuilder
    private var eyes: some View {
        ForEach([-1.0, 1.0], id: \.self) { side in
            eye(side: side)
                .position(x: size * (0.5 + side * 0.1), y: size * 0.29)
        }
    }

    @ViewBuilder
    private func eye(side: Double) -> some View {
        switch expression {
        case .hit:
            CrossShape()
                .fill(Theme.outline)
                .frame(width: size * 0.09, height: size * 0.09)
        case .dazed:
            SpiralShape()
                .stroke(Theme.outline, style: StrokeStyle(lineWidth: line * 0.8, lineCap: .round))
                .frame(width: size * 0.12, height: size * 0.12)
                .rotationEffect(.degrees(side * 90))
        case .idle, .surprised:
            if isBlinking && expression == .idle {
                EyelidShape()
                    .stroke(Theme.outline, style: StrokeStyle(lineWidth: line, lineCap: .round))
                    .frame(width: size * 0.11, height: size * 0.05)
            } else {
                openEye(wide: expression == .surprised)
            }
        }
    }

    private func openEye(wide: Bool) -> some View {
        let width = size * (wide ? 0.15 : 0.12)
        let height = size * (wide ? 0.19 : 0.15)
        let pupil = size * (wide ? 0.045 : 0.065)
        return Ellipse()
            .fill(.white)
            .overlay { Ellipse().stroke(Theme.outline, lineWidth: line) }
            .overlay {
                Circle()
                    .fill(Theme.outline)
                    .frame(width: pupil, height: pupil)
                    .overlay(alignment: .topTrailing) {
                        Circle().fill(.white).frame(width: pupil * 0.38, height: pupil * 0.38)
                    }
                    .offset(y: wide ? 0 : height * 0.08)
            }
            .frame(width: width, height: height)
    }

    private var nose: some View {
        Ellipse()
            .fill(Theme.nose)
            .overlay { Ellipse().stroke(Theme.outline, lineWidth: line) }
            .overlay(alignment: .topTrailing) {
                Ellipse()
                    .fill(.white.opacity(0.7))
                    .frame(width: size * 0.035, height: size * 0.022)
                    .padding(size * 0.018)
            }
            .frame(width: size * 0.15, height: size * 0.1)
            .position(x: size * 0.5, y: size * 0.42)
    }

    @ViewBuilder
    private var mouth: some View {
        if expression == .surprised {
            Ellipse()
                .fill(Theme.outline)
                .frame(width: size * 0.07, height: size * 0.08)
                .position(x: size * 0.5, y: size * 0.53)
        } else {
            HStack(spacing: size * 0.008) {
                ForEach(0..<2, id: \.self) { _ in
                    UnevenRoundedRectangle(bottomLeadingRadius: size * 0.012, bottomTrailingRadius: size * 0.012)
                        .fill(Theme.cream)
                        .overlay {
                            UnevenRoundedRectangle(bottomLeadingRadius: size * 0.012, bottomTrailingRadius: size * 0.012)
                                .stroke(Theme.outline, lineWidth: line * 0.7)
                        }
                        .frame(width: size * 0.045, height: size * 0.065)
                }
            }
            .rotationEffect(.degrees(expression == .hit ? -8 : 0))
            .position(x: size * 0.5, y: size * 0.505)
        }
    }

    // MARK: - Headgear

    @ViewBuilder
    private var headgearView: some View {
        switch headgear {
        case .none:
            EmptyView()
        case .hardHat:
            HardHatView(size: size, lineWidth: line)
                .position(x: size * 0.5, y: size * 0.12)
                .rotationEffect(.degrees(expression == .hit ? -12 : 0), anchor: .center)
        case .snowCap:
            SnowCapView(size: size, lineWidth: line)
                .position(x: size * 0.5, y: size * 0.1)
                .rotationEffect(.degrees(expression == .hit ? -10 : 0), anchor: .center)
        case .armyHelmet(let dented):
            ChinStrapShape()
                .stroke(Theme.outline, style: StrokeStyle(lineWidth: line * 2.6, lineCap: .round, lineJoin: .round))
                .overlay {
                    ChinStrapShape()
                        .stroke(Color(Palette.helmet.darkened(by: 0.3)), style: StrokeStyle(lineWidth: line * 1.2, lineCap: .round, lineJoin: .round))
                }
                .frame(width: size, height: size)
                .rotationEffect(.degrees(helmetTilt(dented: dented)), anchor: .center)
            ArmyHelmetView(size: size, lineWidth: line, isDented: dented)
                .position(x: size * 0.5, y: size * 0.12)
                .rotationEffect(.degrees(helmetTilt(dented: dented)), anchor: .center)
        }
    }

    private func helmetTilt(dented: Bool) -> Double {
        if expression == .hit { return -14 }
        return dented ? 7 : 0
    }
}

/// Four-point glints that twinkle around a golden mole.
struct SparklesView: View {
    let size: CGFloat

    var body: some View {
        TimelineView(.animation) { timeline in
            let sparkles = SparkleField.sparkles(at: timeline.date.timeIntervalSinceReferenceDate)
            ZStack {
                ForEach(sparkles.indices, id: \.self) { index in
                    let sparkle = sparkles[index]
                    StarShape(points: 4, innerRatio: 0.28)
                        .fill(index.isMultiple(of: 2) ? Color.white : Theme.gold)
                        .overlay { StarShape(points: 4, innerRatio: 0.28).stroke(Theme.outline.opacity(0.6), lineWidth: 1) }
                        .frame(width: size * 0.23, height: size * 0.23)
                        .scaleEffect(sparkle.scale)
                        .position(x: size * sparkle.x, y: size * sparkle.y)
                }
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
    }
}

/// Little clouds of frosty breath drifting out of an ice mole's mouth.
struct FrostBreathView: View {
    let size: CGFloat

    var body: some View {
        TimelineView(.animation) { timeline in
            let puffs = FrostBreath.puffs(at: timeline.date.timeIntervalSinceReferenceDate)
            ZStack {
                ForEach(puffs.indices, id: \.self) { index in
                    let puff = puffs[index]
                    Circle()
                        .fill(Color.white.opacity(0.85 * puff.opacity))
                        .overlay { Circle().stroke(Color(Palette.iceFur).opacity(puff.opacity), lineWidth: max(1, size * 0.012)) }
                        .frame(width: size * puff.diameter, height: size * puff.diameter)
                        .position(x: size * puff.x, y: size * puff.y)
                }
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
    }
}

/// A heap of snow with icicles dripping off the brim.
private struct SnowCapView: View {
    let size: CGFloat
    let lineWidth: CGFloat

    var body: some View {
        ZStack(alignment: .bottom) {
            SnowCapShape()
                .fill(Color.white)
                .overlay { SnowCapShape().stroke(Theme.outline, style: StrokeStyle(lineWidth: lineWidth, lineJoin: .round)) }
            HStack(alignment: .top, spacing: size * 0.04) {
                ForEach([0.05, 0.075, 0.045], id: \.self) { length in
                    IcicleShape()
                        .fill(Theme.ice)
                        .overlay { IcicleShape().stroke(Theme.outline, style: StrokeStyle(lineWidth: lineWidth * 0.7, lineJoin: .round)) }
                        .frame(width: size * 0.05, height: size * length)
                }
            }
            .offset(x: size * 0.16, y: size * 0.05)
        }
        .frame(width: size * 0.62, height: size * 0.2)
    }
}

/// Three lumpy mounds of snow sitting on the head.
struct SnowCapShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.minX + w * 0.3, y: rect.minY + h * 0.25), control: CGPoint(x: rect.minX + w * 0.02, y: rect.minY + h * 0.2))
        path.addQuadCurve(to: CGPoint(x: rect.minX + w * 0.62, y: rect.minY + h * 0.1), control: CGPoint(x: rect.minX + w * 0.45, y: rect.minY - h * 0.25))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY), control: CGPoint(x: rect.maxX + w * 0.02, y: rect.minY + h * 0.05))
        path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY), control: CGPoint(x: rect.midX, y: rect.maxY + h * 0.25))
        path.closeSubpath()
        return path
    }
}

struct IcicleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.maxY), control: CGPoint(x: rect.maxX * 0.85, y: rect.midY))
        path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.minY), control: CGPoint(x: rect.minX + rect.width * 0.15, y: rect.midY))
        path.closeSubpath()
        return path
    }
}

private struct HardHatView: View {
    let size: CGFloat
    let lineWidth: CGFloat

    var body: some View {
        ZStack {
            UnevenRoundedRectangle(topLeadingRadius: size * 0.3, topTrailingRadius: size * 0.3, style: .continuous)
                .fill(Theme.mustard)
                .overlay(alignment: .top) {
                    Capsule()
                        .fill(Color(Palette.mustard.darkened(by: 0.15)))
                        .frame(width: size * 0.07, height: size * 0.2)
                }
                .overlay {
                    UnevenRoundedRectangle(topLeadingRadius: size * 0.3, topTrailingRadius: size * 0.3, style: .continuous)
                        .stroke(Theme.outline, lineWidth: lineWidth)
                }
                .frame(width: size * 0.56, height: size * 0.2)
                .offset(y: -size * 0.03)
            Capsule()
                .fill(Theme.mustard)
                .overlay { Capsule().stroke(Theme.outline, lineWidth: lineWidth) }
                .frame(width: size * 0.74, height: size * 0.07)
                .offset(y: size * 0.07)
            Circle()
                .fill(Theme.cream)
                .overlay { Circle().stroke(Theme.outline, lineWidth: lineWidth * 0.8) }
                .frame(width: size * 0.13, height: size * 0.13)
                .offset(y: -size * 0.02)
        }
    }
}

private struct ArmyHelmetView: View {
    let size: CGFloat
    let lineWidth: CGFloat
    let isDented: Bool

    private var dome: HelmetDomeShape { HelmetDomeShape(dentDepth: isDented ? 0.32 : 0) }
    private var dark: Color { Color(Palette.helmet.darkened(by: 0.3)) }

    var body: some View {
        ZStack {
            dome
                .fill(Theme.helmet)
                .overlay {
                    ZStack {
                        camo(x: -0.17, y: -0.01, width: 0.15, height: 0.08, angle: -20)
                        camo(x: 0.15, y: -0.03, width: 0.12, height: 0.07, angle: 30)
                        camo(x: -0.01, y: 0.01, width: 0.1, height: 0.06, angle: 5)
                        Ellipse()
                            .fill(.white.opacity(0.22))
                            .frame(width: size * 0.1, height: size * 0.05)
                            .rotationEffect(.degrees(-25))
                            .offset(x: -size * 0.15, y: -size * 0.07)
                    }
                    .clipShape(dome)
                }
                .overlay { dome.stroke(Theme.outline, style: StrokeStyle(lineWidth: lineWidth, lineJoin: .round)) }
                .overlay {
                    if isDented { cracks }
                }
                .frame(width: size * 0.62, height: size * 0.31)
                .offset(y: -size * 0.07)
            Capsule()
                .fill(dark)
                .overlay { Capsule().stroke(Theme.outline, lineWidth: lineWidth) }
                .frame(width: size * 0.76, height: size * 0.075)
                .offset(y: size * 0.085)
        }
    }

    private func camo(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, angle: Double) -> some View {
        Ellipse()
            .fill(dark)
            .frame(width: size * width, height: size * height)
            .rotationEffect(.degrees(angle))
            .offset(x: size * x, y: size * y)
    }

    private var cracks: some View {
        CrackShape()
            .stroke(Theme.outline, style: StrokeStyle(lineWidth: lineWidth * 0.75, lineCap: .round, lineJoin: .round))
    }
}

/// The helmet's dome: a half-ellipse sitting on a flat base. `dentDepth`
/// (0...1, as a fraction of the height) pushes a notch into the crown.
/// The helmet's strap, from each end of the brim down round under the chin.
/// It gives the helmet mole an outline the hard hat doesn't have, so the two
/// can be told apart without colour.
struct ChinStrapShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + w * 0.2, y: rect.minY + h * 0.2))
        path.addQuadCurve(
            to: CGPoint(x: rect.midX, y: rect.minY + h * 0.6),
            control: CGPoint(x: rect.minX + w * 0.2, y: rect.minY + h * 0.6)
        )
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - w * 0.2, y: rect.minY + h * 0.2),
            control: CGPoint(x: rect.maxX - w * 0.2, y: rect.minY + h * 0.6)
        )
        return path
    }
}

struct HelmetDomeShape: Shape {
    var dentDepth: CGFloat = 0

    var animatableData: CGFloat {
        get { dentDepth }
        set { dentDepth = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let width = rect.width
        let height = rect.height
        let dentCentreX = rect.minX + width * 0.58
        let dentHalfWidth = width * 0.14
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addCurve(
            to: CGPoint(x: dentCentreX - dentHalfWidth, y: rect.minY + height * 0.02),
            control1: CGPoint(x: rect.minX, y: rect.minY + height * 0.35),
            control2: CGPoint(x: rect.minX + width * 0.2, y: rect.minY - height * 0.02)
        )
        path.addQuadCurve(
            to: CGPoint(x: dentCentreX + dentHalfWidth, y: rect.minY + height * 0.05),
            control: CGPoint(x: dentCentreX, y: rect.minY + height * (dentDepth * 2 - 0.03))
        )
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.maxY),
            control1: CGPoint(x: rect.maxX - width * 0.1, y: rect.minY + height * 0.08),
            control2: CGPoint(x: rect.maxX, y: rect.minY + height * 0.4)
        )
        path.closeSubpath()
        return path
    }
}

/// Two jagged cracks running down from the dent in the helmet's crown.
struct CrackShape: Shape {
    func path(in rect: CGRect) -> Path {
        let width = rect.width
        let height = rect.height
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + width * x, y: rect.minY + height * y)
        }
        var path = Path()
        path.move(to: point(0.56, 0.3))
        path.addLine(to: point(0.5, 0.48))
        path.addLine(to: point(0.55, 0.58))
        path.addLine(to: point(0.47, 0.8))
        path.move(to: point(0.62, 0.32))
        path.addLine(to: point(0.7, 0.5))
        path.addLine(to: point(0.66, 0.6))
        return path
    }
}

/// Positions of stars circling a dazed head, as seen slightly from above: an
/// ellipse orbit where stars at the back (top of the ellipse) shrink for depth.
nonisolated enum HitStarOrbit {
    static let period: TimeInterval = 0.9

    struct Star: Equatable {
        let x: Double
        let y: Double
        let scale: Double
    }

    static func stars(at elapsed: TimeInterval, count: Int = 3, radiusX: Double, radiusY: Double) -> [Star] {
        guard count > 0 else { return [] }
        let base = elapsed / period * 2 * .pi
        return (0..<count).map { index in
            let angle = base + Double(index) * 2 * .pi / Double(count)
            let depth = sin(angle)
            return Star(x: cos(angle) * radiusX, y: depth * radiusY, scale: 0.8 + 0.2 * depth)
        }
    }
}

private struct HitStarsView: View {
    let size: CGFloat
    @State private var startedAt = Date.now

    var body: some View {
        TimelineView(.animation) { timeline in
            let stars = HitStarOrbit.stars(
                at: timeline.date.timeIntervalSince(startedAt),
                radiusX: size * 0.3,
                radiusY: size * 0.07
            )
            ZStack {
                ForEach(stars.indices, id: \.self) { index in
                    let star = stars[index]
                    StarShape()
                        .fill(Theme.gold)
                        .overlay { StarShape().stroke(Theme.outline, lineWidth: max(1, size * 0.015)) }
                        .frame(width: size * 0.13, height: size * 0.13)
                        .scaleEffect(star.scale)
                        .offset(x: star.x, y: star.y)
                }
            }
        }
    }
}

/// A bean: domed head, shoulders slightly wider than the top, running off the
/// bottom of the frame so the hole hides the rest.
struct MoleBodyShape: Shape {
    func path(in rect: CGRect) -> Path {
        let width = rect.width
        let height = rect.height
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + width * 0.06, y: rect.maxY))
        path.addCurve(
            to: CGPoint(x: rect.minX, y: rect.minY + height * 0.4),
            control1: CGPoint(x: rect.minX - width * 0.03, y: rect.minY + height * 0.78),
            control2: CGPoint(x: rect.minX - width * 0.02, y: rect.minY + height * 0.55)
        )
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.minY),
            control1: CGPoint(x: rect.minX + width * 0.02, y: rect.minY + height * 0.12),
            control2: CGPoint(x: rect.minX + width * 0.22, y: rect.minY)
        )
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + height * 0.4),
            control1: CGPoint(x: rect.maxX - width * 0.22, y: rect.minY),
            control2: CGPoint(x: rect.maxX - width * 0.02, y: rect.minY + height * 0.12)
        )
        path.addCurve(
            to: CGPoint(x: rect.maxX - width * 0.06, y: rect.maxY),
            control1: CGPoint(x: rect.maxX + width * 0.02, y: rect.minY + height * 0.55),
            control2: CGPoint(x: rect.maxX + width * 0.03, y: rect.minY + height * 0.78)
        )
        path.closeSubpath()
        return path
    }
}

struct EyelidShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY), control: CGPoint(x: rect.midX, y: rect.maxY * 1.6))
        return path
    }
}

struct SpiralShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let centre = CGPoint(x: rect.midX, y: rect.midY)
        let maxRadius = min(rect.width, rect.height) / 2
        let turns = 2.25
        let steps = 60
        for step in 0...steps {
            let progress = Double(step) / Double(steps)
            let angle = progress * turns * 2 * .pi
            let radius = maxRadius * progress
            let point = CGPoint(x: centre.x + cos(angle) * radius, y: centre.y + sin(angle) * radius)
            step == 0 ? path.move(to: point) : path.addLine(to: point)
        }
        return path
    }
}

#Preview("Expressions") {
    HStack(spacing: 12) {
        ForEach(MoleExpression.allCases, id: \.self) { expression in
            MoleCharacterView(expression: expression, size: 140)
        }
        MoleCharacterView(isBlinking: true, size: 140)
    }
    .padding()
    .background(Theme.sky)
}
