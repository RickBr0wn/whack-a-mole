import SwiftUI

/// The King Mole: a bigger, darker mole in a jewelled crown and a red cape.
/// Drawn in the same unit square as the other characters so it sits in a hole.
struct KingMoleCharacterView: View {
    var expression: MoleExpression = .idle
    var size: CGFloat = 140

    private var line: CGFloat { max(1.5, size * 0.028) }

    var body: some View {
        ZStack {
            cape
            MoleCharacterView(expression: expression, headgear: .none, coat: .royal, size: size)
            collar
            moustache
                .frame(width: size * 0.36, height: size * 0.09)
                .position(x: size * 0.5, y: size * 0.415)
            crown
                .frame(width: size * 0.46, height: size * 0.26)
                .position(x: size * 0.5, y: size * 0.04)
        }
        .frame(width: size, height: size)
    }

    private var cape: some View {
        let shape = CapeShape()
        return shape
            .fill(LinearGradient(colors: [Theme.tentRed, Theme.tentRed.opacity(0.75)], startPoint: .top, endPoint: .bottom))
            .overlay { shape.stroke(Theme.outline, lineWidth: line) }
            .frame(width: size * 1.0, height: size * 0.6)
            .position(x: size * 0.5, y: size * 0.78)
    }

    /// The ermine collar, white with black tufts, across the shoulders.
    private var collar: some View {
        Capsule()
            .fill(Theme.cream)
            .overlay {
                HStack(spacing: size * 0.09) {
                    ForEach(0..<5, id: \.self) { _ in
                        Capsule().fill(Theme.outline).frame(width: size * 0.018, height: size * 0.04)
                    }
                }
            }
            .overlay { Capsule().stroke(Theme.outline, lineWidth: line) }
            .frame(width: size * 0.82, height: size * 0.11)
            .position(x: size * 0.5, y: size * 0.56)
    }

    private var moustache: some View {
        MoustacheShape()
            .fill(Theme.outline.opacity(0.85))
    }

    private var crown: some View {
        let shape = CrownShape()
        return ZStack {
            shape.fill(Theme.gold)
            shape.stroke(Theme.outline, style: StrokeStyle(lineWidth: line, lineJoin: .round))
            HStack(spacing: size * 0.05) {
                gem(Theme.tentRed)
                gem(Theme.skyDeep)
                gem(Theme.tentRed)
            }
            .offset(y: size * 0.06)
        }
        .shadow(color: Theme.gold.opacity(0.7), radius: size * 0.05)
    }

    private func gem(_ color: Color) -> some View {
        Circle()
            .fill(color)
            .overlay { Circle().stroke(Theme.outline, lineWidth: line * 0.7) }
            .frame(width: size * 0.06, height: size * 0.06)
    }
}

/// A three-pointed crown with a flat band along the bottom.
struct CrownShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        return IconGeometry.polygon([
            CGPoint(x: rect.minX, y: rect.maxY),
            CGPoint(x: rect.minX, y: rect.minY + h * 0.25),
            CGPoint(x: rect.minX + w * 0.25, y: rect.minY + h * 0.55),
            CGPoint(x: rect.midX, y: rect.minY),
            CGPoint(x: rect.maxX - w * 0.25, y: rect.minY + h * 0.55),
            CGPoint(x: rect.maxX, y: rect.minY + h * 0.25),
            CGPoint(x: rect.maxX, y: rect.maxY),
        ])
    }
}

/// A curly handlebar moustache: two lobes meeting under the nose.
private struct MoustacheShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let mid = CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.2)
        for side in [-1.0, 1.0] {
            let tip = CGPoint(x: rect.midX + side * rect.width / 2, y: rect.minY)
            path.move(to: mid)
            path.addQuadCurve(to: tip, control: CGPoint(x: rect.midX + side * rect.width * 0.3, y: rect.maxY * 1.3))
            path.addQuadCurve(to: mid, control: CGPoint(x: rect.midX + side * rect.width * 0.25, y: rect.minY + rect.height * 0.55))
        }
        return path
    }
}

/// A cape that flares out from the shoulders.
private struct CapeShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + rect.width * 0.12, y: rect.minY + rect.height * 0.05))
        path.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.12, y: rect.minY + rect.height * 0.05))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY), control: CGPoint(x: rect.maxX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.minX + rect.width * 0.12, y: rect.minY + rect.height * 0.05), control: CGPoint(x: rect.minX, y: rect.midY))
        path.closeSubpath()
        return path
    }
}

#Preview {
    HStack(spacing: 30) {
        KingMoleCharacterView()
        KingMoleCharacterView(expression: .dazed)
    }
    .padding(40)
    .background(Theme.grass)
}
