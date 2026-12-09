import SwiftUI

/// The whack-a-mole cabinet: a wooden body with a marquee of carnival bulbs
/// along the top and a mown-grass deck that holds the holes.
struct MachineView<Deck: View>: View {
    var fever: FeverDisplay = .off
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
                    .overlay {
                        if fever.isActive {
                            FeverGlowView(cornerRadius: Self.cornerRadius, isEnding: fever.isEnding)
                                .transition(.opacity)
                        }
                    }
                    .animation(.easeInOut(duration: 0.25), value: fever.isActive)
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
            TimelineView(.animation(paused: !fever.isActive)) { timeline in
                let time = timeline.date.timeIntervalSinceReferenceDate
                ForEach(centres.indices, id: \.self) { index in
                    let colour = bulbColour(MarqueeChase.colourIndex(bulb: index, at: time, isFever: fever.isActive))
                    let haloRadius: CGFloat = fever.isActive ? 13 : 10
                    ZStack {
                        Circle()
                            .fill(RadialGradient(colors: [colour.opacity(0.75), colour.opacity(0)], center: .center, startRadius: 3, endRadius: haloRadius))
                            .frame(width: haloRadius * 2, height: haloRadius * 2)
                        Circle()
                            .fill(colour)
                            .overlay { Circle().stroke(Theme.outline, lineWidth: 2) }
                            .frame(width: 11, height: 11)
                    }
                    .position(x: centres[index], y: Self.marqueeHeight / 2 + 4)
                }
            }
        }
        .frame(height: Self.marqueeHeight + 8)
    }

    private func bulbColour(_ index: Int) -> Color {
        if fever.isActive {
            return [Theme.tentRed, Theme.gold, Theme.cream][index]
        }
        return index == 0 ? Theme.gold : Theme.cream
    }
}

#Preview("Machine") {
    MachineView {
        Color.clear.frame(width: 420, height: 230)
    }
    .padding(30)
    .background(Theme.sky)
}
