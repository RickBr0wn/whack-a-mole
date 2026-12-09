import SwiftUI

/// The game's name on a wooden carnival sign ringed with chasing bulbs.
struct TitleSignView: View {
    var width: CGFloat = 340

    private var height: CGFloat { width * 0.5 }
    private var cornerRadius: CGFloat { width * 0.09 }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        ZStack {
            shape
                .fill(Theme.tentRed)
                .overlay { shape.inset(by: width * 0.045).fill(Theme.wood) }
                .overlay { shape.strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
                .overlay {
                    shape
                        .inset(by: width * 0.045)
                        .stroke(Theme.outline, lineWidth: 2.5)
                }
                .background { shape.fill(Theme.outline).offset(y: 7) }
            bulbs
            VStack(spacing: -width * 0.03) {
                CarnivalText("WHACK·A", size: width * 0.15, fill: Theme.cream)
                CarnivalText("MOLE!", size: width * 0.2, fill: Theme.gold)
            }
            .rotationEffect(.degrees(-3))
        }
        .carnivalTextCap(.large)
        .frame(width: width, height: height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Whack-a-Mole"))
        .accessibilityAddTraits(.isHeader)
    }

    private var bulbs: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, _ in
                let points = TitleSignBulbs.positions(width: width, height: height, inset: width * 0.0225, spacing: width * 0.075)
                let diameter = width * 0.03
                for (index, point) in points.enumerated() {
                    let colour = [Theme.gold, Theme.cream, Theme.mustard][MarqueeChase.colourIndex(bulb: index, at: time * 0.35, isFever: true)]
                    let bulb = Path(ellipseIn: CGRect(x: point.x - diameter / 2, y: point.y - diameter / 2, width: diameter, height: diameter))
                    var glow = context
                    glow.addFilter(.shadow(color: colour.opacity(0.9), radius: 4))
                    glow.fill(bulb, with: .color(colour))
                    context.stroke(bulb, with: .color(Theme.outline), lineWidth: 1.5)
                }
            }
        }
        .frame(width: width, height: height)
    }
}

/// Evenly spaced bulb positions around the sign's border, clockwise from the
/// top-left, skipping the rounded corners.
nonisolated enum TitleSignBulbs {
    static func positions(width: CGFloat, height: CGFloat, inset: CGFloat, spacing: CGFloat) -> [CGPoint] {
        let left = inset + spacing
        let right = width - inset - spacing
        let top = inset
        let bottom = height - inset
        var points: [CGPoint] = []
        for x in stride(from: left, through: right, by: spacing) { points.append(CGPoint(x: x, y: top)) }
        for y in stride(from: top + spacing, through: bottom - spacing, by: spacing) { points.append(CGPoint(x: width - inset, y: y)) }
        for x in stride(from: right, through: left, by: -spacing) { points.append(CGPoint(x: x, y: bottom)) }
        for y in stride(from: bottom - spacing, through: top + spacing, by: -spacing) { points.append(CGPoint(x: inset, y: y)) }
        return points
    }
}

#Preview {
    TitleSignView()
        .padding(40)
        .background(Theme.sky)
}
