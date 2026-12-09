import SwiftUI

/// The whack-a-mole cabinet: a wooden body with a marquee of carnival bulbs
/// along the top and a mown-grass deck that holds the holes.
struct MachineView<Deck: View>: View {
    @ViewBuilder var deck: Deck

    static var frameThickness: CGFloat { 18 }
    static var marqueeHeight: CGFloat { 22 }
    private static var cornerRadius: CGFloat { 30 }
    private static var shadowDepth: CGFloat { 7 }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
        deck
            .padding(14)
            .background { grassDeck }
            .padding(.horizontal, Self.frameThickness)
            .padding(.bottom, Self.frameThickness)
            .padding(.top, Self.marqueeHeight + 6)
            .background {
                shape
                    .fill(Theme.wood)
                    .overlay {
                        Canvas { context, size in
                            for seam in SignPanelLayout.plankSeams(height: size.height, preferredPlankHeight: 40) {
                                var line = Path()
                                line.move(to: CGPoint(x: 0, y: seam))
                                line.addLine(to: CGPoint(x: size.width, y: seam))
                                context.stroke(line, with: .color(Theme.woodDark.opacity(0.6)), lineWidth: 2)
                            }
                        }
                        .clipShape(shape)
                    }
                    .overlay(alignment: .top) { marquee }
                    .overlay { shape.strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
                    .background { shape.fill(Theme.outline).offset(y: Self.shadowDepth) }
            }
            .padding(.bottom, Self.shadowDepth)
    }

    private var grassDeck: some View {
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
        return shape
            .fill(Theme.grass)
            .overlay {
                Canvas { context, size in
                    let stripeWidth: CGFloat = 28
                    var x: CGFloat = 0
                    var isDark = false
                    while x < size.width {
                        if isDark {
                            context.fill(Path(CGRect(x: x, y: 0, width: stripeWidth, height: size.height)), with: .color(Theme.grassDark.opacity(0.18)))
                        }
                        x += stripeWidth
                        isDark.toggle()
                    }
                    let topShadow = Path(CGRect(x: 0, y: 0, width: size.width, height: 10))
                    context.fill(topShadow, with: .linearGradient(
                        Gradient(colors: [Theme.outline.opacity(0.35), .clear]),
                        startPoint: .zero, endPoint: CGPoint(x: 0, y: 10)
                    ))
                }
                .clipShape(shape)
            }
            .overlay { shape.strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
    }

    private var marquee: some View {
        GeometryReader { geometry in
            let centres = MarqueeLayout.bulbCentres(width: geometry.size.width, inset: 34, preferredSpacing: 30)
            ForEach(centres.indices, id: \.self) { index in
                Circle()
                    .fill(index.isMultiple(of: 2) ? Theme.gold : Theme.cream)
                    .overlay { Circle().stroke(Theme.outline, lineWidth: 2) }
                    .shadow(color: Theme.gold.opacity(0.8), radius: 4)
                    .frame(width: 11, height: 11)
                    .position(x: centres[index], y: Self.marqueeHeight / 2 + 4)
            }
        }
        .frame(height: Self.marqueeHeight + 8)
    }
}

#Preview("Machine") {
    MachineView {
        Color.clear.frame(width: 420, height: 230)
    }
    .padding(30)
    .background(Theme.sky)
}
