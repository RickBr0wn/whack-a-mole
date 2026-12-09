import SwiftUI

/// The mole drawn entirely from shapes in a unit square scaled to `size`.
/// The body runs off the bottom edge so the hole's front lip can hide it.
struct MoleCharacterView: View {
    var expression: MoleExpression = .idle
    var headgear: MoleHeadgear = .hardHat
    var isBlinking = false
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
            .fill(Theme.moleFur)
            .overlay {
                Ellipse()
                    .fill(Color(Palette.moleFur.darkened(by: 0.2)))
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
            .frame(width: size * 0.7, height: size * 1.0)
            .position(x: size * 0.5, y: size * 0.56)
    }

    private var belly: some View {
        Ellipse()
            .fill(Theme.moleBelly)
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
        }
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
                .frame(width: size * 0.08, height: size * 0.08)
                .offset(y: -size * 0.01)
        }
    }
}

private struct HitStarsView: View {
    let size: CGFloat
    @State private var isSpinning = false

    var body: some View {
        ZStack {
            ForEach(0..<3, id: \.self) { index in
                StarShape()
                    .fill(Theme.gold)
                    .overlay { StarShape().stroke(Theme.outline, lineWidth: max(1, size * 0.015)) }
                    .frame(width: size * 0.15, height: size * 0.15)
                    .offset(x: size * 0.32)
                    .rotationEffect(.degrees(Double(index) * 120))
            }
        }
        .scaleEffect(x: 1, y: 0.35)
        .rotationEffect(.degrees(isSpinning ? 360 : 0))
        .onAppear {
            withAnimation(.linear(duration: 0.9).repeatForever(autoreverses: false)) {
                isSpinning = true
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
