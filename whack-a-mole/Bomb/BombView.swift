import SwiftUI

struct BombView: View {
    let viewModel: BombViewModel

    @State private var appearedAt = Date.now

    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            TimelineView(.animation(paused: viewModel.isExploded)) { timeline in
                let elapsed = timeline.date.timeIntervalSince(appearedAt)
                BombMoleCharacterView(
                    expression: viewModel.expression,
                    eyesGlowing: BombSignals.eyesGlowing(at: elapsed),
                    sparkScale: BombSignals.sparkScale(at: elapsed),
                    size: size
                )
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .keyframeAnimator(initialValue: 1.0, trigger: viewModel.isExploded) { content, scale in
            content.scaleEffect(scale)
        } keyframes: { _ in
            CubicKeyframe(1.3, duration: 0.08)
            CubicKeyframe(0.95, duration: 0.12)
            CubicKeyframe(1.0, duration: 0.1)
        }
    }
}

#Preview("Bomb in hole") {
    ZStack(alignment: .bottom) {
        HoleBackView()
            .frame(width: 240, height: 240 / HoleGeometry.aspectRatio)
        BombView(viewModel: .preview)
            .frame(width: 200, height: 200)
            .padding(.bottom, 20)
        HoleFrontView()
            .frame(width: 240, height: 240 / HoleGeometry.aspectRatio)
    }
    .padding()
    .background(Theme.grass)
}
