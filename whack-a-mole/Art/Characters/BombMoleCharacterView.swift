import SwiftUI

/// The Bomb Mole: a black mole with a lit fuse, glowing red eyes and a fanged
/// grin. Shares the mole's silhouette so it reads as "a mole, but wrong",
/// while the fuse and colour make it distinct even when blurred by motion.
struct BombMoleCharacterView: View {
    var expression: BombExpression = .menacing
    var eyesGlowing = true
    var sparkScale: Double = 1
    var size: CGFloat = 120

    private var line: CGFloat { max(1.5, size * 0.028) }
    private var isExploded: Bool { expression == .exploded }
    private var bodyColor: Color { isExploded ? Color(Palette.bomb.darkened(by: 0.4)) : Theme.bomb }

    var body: some View {
        ZStack {
            fuse
            bodyShape
            eyes
            grin
            if isExploded { soot }
        }
        .frame(width: size, height: size)
    }

    private var bodyShape: some View {
        let shape = MoleBodyShape()
        return shape
            .fill(bodyColor)
            .overlay {
                Ellipse()
                    .fill(.white.opacity(0.18))
                    .frame(width: size * 0.12, height: size * 0.22)
                    .rotationEffect(.degrees(25))
                    .offset(x: size * 0.18, y: -size * 0.26)
            }
            .overlay { shape.stroke(Theme.outline, lineWidth: line) }
            .frame(width: size * 0.7, height: size)
            .position(x: size * 0.5, y: size * 0.68)
    }

    @ViewBuilder
    private var fuse: some View {
        FuseShape()
            .stroke(Theme.wood, style: StrokeStyle(lineWidth: line * 2.2, lineCap: .round))
            .overlay {
                FuseShape().stroke(Theme.outline, style: StrokeStyle(lineWidth: line * 0.8, lineCap: .round, dash: [line, line * 1.6]))
            }
            .frame(width: size * 0.24, height: size * 0.15)
            .position(x: size * 0.61, y: size * 0.12)
        Capsule()
            .fill(Color(Palette.bomb.darkened(by: 0.2)))
            .overlay { Capsule().stroke(Theme.outline, lineWidth: line) }
            .frame(width: size * 0.16, height: size * 0.07)
            .position(x: size * 0.5, y: size * 0.19)
        if !isExploded {
            SparkView(size: size * 0.2, lineWidth: line * 0.8)
                .scaleEffect(sparkScale)
                .position(x: size * 0.73, y: size * 0.06)
        }
    }

    @ViewBuilder
    private var eyes: some View {
        ForEach([-1.0, 1.0], id: \.self) { side in
            Group {
                if isExploded {
                    CrossShape()
                        .fill(Theme.cream)
                        .frame(width: size * 0.09, height: size * 0.09)
                } else {
                    angryEye(side: side)
                }
            }
            .position(x: size * (0.5 + side * 0.11), y: size * 0.42)
        }
    }

    private func angryEye(side: Double) -> some View {
        ZStack {
            Ellipse()
                .fill(eyesGlowing ? Theme.tentRed : Color(Palette.tentRed.darkened(by: 0.55)))
                .overlay { Ellipse().stroke(Theme.outline, lineWidth: line * 0.7) }
                .overlay {
                    Circle()
                        .fill(eyesGlowing ? Theme.gold : Color(Palette.gold.darkened(by: 0.6)))
                        .frame(width: size * 0.035, height: size * 0.035)
                }
                .frame(width: size * 0.12, height: size * 0.11)
                .shadow(color: eyesGlowing ? Theme.tentRed.opacity(0.9) : .clear, radius: eyesGlowing ? size * 0.04 : 0)
            Capsule()
                .fill(Theme.outline)
                .frame(width: size * 0.15, height: size * 0.035)
                .rotationEffect(.degrees(-side * 22))
                .offset(x: -side * size * 0.01, y: -size * 0.065)
        }
    }

    private var grin: some View {
        GrinShape()
            .fill(isExploded ? Color.gray : Theme.cream)
            .overlay { GrinShape().stroke(Theme.outline, lineWidth: line * 0.8) }
            .frame(width: size * 0.26, height: size * 0.09)
            .position(x: size * 0.5, y: size * 0.57)
    }

    private var soot: some View {
        ForEach(0..<3, id: \.self) { index in
            Circle()
                .fill(Color.gray.opacity(0.55))
                .frame(width: size * (0.1 + 0.03 * Double(index)))
                .position(x: size * (0.4 + 0.11 * Double(index)), y: size * (0.16 - 0.05 * Double(index)))
        }
    }
}

private struct SparkView: View {
    let size: CGFloat
    let lineWidth: CGFloat

    var body: some View {
        ZStack {
            StarShape(points: 8, innerRatio: 0.45)
                .fill(Theme.mustard)
                .overlay { StarShape(points: 8, innerRatio: 0.45).stroke(Theme.outline, lineWidth: lineWidth) }
            StarShape(points: 6, innerRatio: 0.5)
                .fill(Theme.cream)
                .frame(width: size * 0.45, height: size * 0.45)
        }
        .frame(width: size, height: size)
    }
}

/// The fuse curls up and to the right from the cap on the bomb's head.
struct FuseShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY),
            control1: CGPoint(x: rect.minX + rect.width * 0.1, y: rect.minY),
            control2: CGPoint(x: rect.maxX - rect.width * 0.3, y: rect.maxY)
        )
        return path
    }
}

/// A wide jagged grin: flat top, zig-zag teeth along the bottom.
struct GrinShape: Shape {
    var teeth = 5

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        let toothWidth = rect.width / CGFloat(teeth)
        for tooth in (0..<teeth).reversed() {
            let left = rect.minX + CGFloat(tooth) * toothWidth
            path.addLine(to: CGPoint(x: left + toothWidth / 2, y: rect.maxY))
            path.addLine(to: CGPoint(x: left, y: rect.minY + rect.height * 0.35))
        }
        path.closeSubpath()
        return path
    }
}

#Preview("Bomb Mole") {
    HStack(spacing: 24) {
        BombMoleCharacterView(size: 140)
        BombMoleCharacterView(eyesGlowing: false, sparkScale: 0.75, size: 140)
        BombMoleCharacterView(expression: .exploded, size: 140)
    }
    .padding(40)
    .background(Theme.sky)
}
