import SwiftUI

/// A hot, spinning ring of colour around the cabinet while Fever is on.
struct FeverGlowView: View {
    let cornerRadius: CGFloat
    var isEnding = false

    var body: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            let gradient = AngularGradient(
                colors: [Theme.tentRed, Theme.mustard, Theme.gold, Theme.cream, Theme.gold, Theme.mustard, Theme.tentRed],
                center: .center,
                angle: .degrees(time * 160)
            )
            let flicker = isEnding ? 0.45 + 0.55 * abs(sin(time * 12)) : 1
            // Plain gold strokes fake the glow (a blur would be recomputed
            // every frame), and drawingGroup shades the spinning gradient on
            // the GPU instead of the CPU.
            ZStack {
                shape.strokeBorder(Theme.gold.opacity(0.2), lineWidth: 18)
                shape.strokeBorder(Theme.gold.opacity(0.35), lineWidth: 12)
                shape.strokeBorder(gradient, lineWidth: 5)
            }
            .drawingGroup()
            .padding(-5)
            .opacity(flicker)
        }
        .allowsHitTesting(false)
    }
}

/// "FEVER ×2" with a bar that drains as Fever runs out.
struct FeverBadgeView: View {
    let fever: FeverDisplay
    var size: CGFloat = 22

    var body: some View {
        VStack(spacing: size * 0.2) {
            HStack(spacing: size * 0.2) {
                FlameShape()
                    .fill(LinearGradient(colors: [Theme.gold, Theme.tentRed], startPoint: .top, endPoint: .bottom))
                    .overlay { FlameShape().stroke(Theme.outline, lineWidth: max(1.5, size * 0.08)) }
                    .frame(width: size * 0.8, height: size)
                CarnivalText(String(localized: "FEVER ×\(GameConstants.feverPointsMultiplier)"), size: size, fill: Theme.gold, outlineWidth: max(1.5, size * 0.08))
            }
            GeometryReader { geometry in
                Capsule()
                    .fill(Theme.outline.opacity(0.6))
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(LinearGradient(colors: [Theme.tentRed, Theme.gold], startPoint: .leading, endPoint: .trailing))
                            .frame(width: geometry.size.width * fever.progress)
                    }
                    .overlay { Capsule().stroke(Theme.outline, lineWidth: 2) }
            }
            .frame(height: size * 0.35)
        }
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Fever, double points")
    }
}

/// A cartoon flame: a teardrop with a flicked tip.
struct FlameShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + w * 0.55, y: rect.minY))
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + h * 0.68),
            control1: CGPoint(x: rect.minX + w * 0.7, y: rect.minY + h * 0.25),
            control2: CGPoint(x: rect.maxX, y: rect.minY + h * 0.38)
        )
        path.addCurve(
            to: CGPoint(x: rect.minX, y: rect.minY + h * 0.68),
            control1: CGPoint(x: rect.maxX, y: rect.maxY + h * 0.02),
            control2: CGPoint(x: rect.minX, y: rect.maxY + h * 0.02)
        )
        path.addCurve(
            to: CGPoint(x: rect.minX + w * 0.55, y: rect.minY),
            control1: CGPoint(x: rect.minX, y: rect.minY + h * 0.4),
            control2: CGPoint(x: rect.minX + w * 0.45, y: rect.minY + h * 0.3)
        )
        path.closeSubpath()
        return path
    }
}

#Preview {
    VStack(spacing: 30) {
        FeverBadgeView(fever: FeverDisplay(remaining: 5.2, duration: 8))
        MachineView(fever: FeverDisplay(remaining: 6, duration: 8)) {
            Color.clear.frame(width: 260, height: 160)
        }
    }
    .padding(40)
    .background(Theme.sky)
}
