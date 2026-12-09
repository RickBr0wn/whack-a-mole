import SwiftUI

struct BurstShape: Shape {
    var spikes = 12
    var innerRatio: CGFloat = 0.72

    func path(in rect: CGRect) -> Path {
        IconGeometry.polygon(BurstGeometry.vertices(in: rect, spikes: spikes, innerRatio: innerRatio))
    }
}

/// The burst itself, still: a jagged balloon with the word on it.
struct ComicBurstView: View {
    let word: ComicWord
    var width: CGFloat = 110

    var body: some View {
        let size = width * word.scale
        ZStack {
            if word.isLoud {
                BurstShape()
                    .fill(Theme.outline)
                    .offset(x: size * 0.03, y: size * 0.04)
                BurstShape()
                    .fill(fill)
                BurstShape(innerRatio: 0.6)
                    .fill(.white.opacity(0.35))
                    .scaleEffect(0.7)
                BurstShape()
                    .stroke(Theme.outline, lineWidth: max(2, size * 0.03))
            }
            CarnivalText(
                word.rawValue,
                size: size * (word.isLoud ? min(0.22, 1.3 / CGFloat(word.rawValue.count)) : 0.24),
                fill: word.isLoud ? Theme.cream : Theme.cream.opacity(0.9),
                outlineWidth: max(1.5, size * 0.025)
            )
        }
        .frame(width: size, height: size * 0.62)
    }

    private var fill: Color {
        switch word {
        case .boom: Theme.tentRed
        case .clank: Theme.skyDeep
        case .ow: Theme.mustard
        case .perfect: Theme.grass
        case .miss: .clear
        default: Theme.gold
        }
    }
}

/// Plays a `ComicPop` when it arrives: the burst slams in oversized and
/// settles, holds, then fades while the points float up from beneath it.
struct ComicPopView: View {
    let pop: ComicPop?
    let width: CGFloat

    @State private var displayed: ComicPop?

    private static let lifetime: TimeInterval = 0.75

    var body: some View {
        ZStack {
            if let displayed {
                ComicPopAnimation(pop: displayed, width: width)
                    .id(displayed.id)
            }
        }
        .allowsHitTesting(false)
        .onChange(of: pop) { _, newPop in
            guard let newPop else { return }
            displayed = newPop
            Task {
                try? await Task.sleep(for: .seconds(Self.lifetime))
                if displayed?.id == newPop.id {
                    displayed = nil
                }
            }
        }
    }
}

private struct ComicPopAnimation: View {
    let pop: ComicPop
    let width: CGFloat

    @State private var hasStarted = false

    var body: some View {
        ZStack {
            ComicBurstView(word: pop.word, width: width)
                .keyframeAnimator(initialValue: BurstValues(), trigger: hasStarted) { content, value in
                    content
                        .scaleEffect(value.scale)
                        .opacity(value.opacity)
                        .offset(y: value.rise)
                } keyframes: { _ in
                    KeyframeTrack(\.scale) {
                        SpringKeyframe(1.25, duration: 0.08)
                        SpringKeyframe(1, duration: 0.14)
                        LinearKeyframe(1, duration: 0.3)
                        LinearKeyframe(0.9, duration: 0.2)
                    }
                    KeyframeTrack(\.opacity) {
                        LinearKeyframe(1, duration: 0.05)
                        LinearKeyframe(1, duration: 0.47)
                        LinearKeyframe(0, duration: 0.2)
                    }
                    KeyframeTrack(\.rise) {
                        LinearKeyframe(0, duration: 0.52)
                        CubicKeyframe(-width * 0.12, duration: 0.2)
                    }
                }
                .rotationEffect(.degrees(pop.tilt))

            if let points = pop.points {
                CarnivalText("+\(points)", size: width * 0.2, fill: Theme.gold, outlineWidth: 2)
                    .keyframeAnimator(initialValue: PointsValues(), trigger: hasStarted) { content, value in
                        content.offset(y: value.rise).opacity(value.opacity)
                    } keyframes: { _ in
                        KeyframeTrack(\.rise) {
                            CubicKeyframe(-width * 0.3, duration: 0.01)
                            CubicKeyframe(-width * 0.5, duration: 0.7)
                        }
                        KeyframeTrack(\.opacity) {
                            LinearKeyframe(0, duration: 0.08)
                            LinearKeyframe(1, duration: 0.07)
                            LinearKeyframe(1, duration: 0.35)
                            LinearKeyframe(0, duration: 0.2)
                        }
                    }
            }
        }
        .onAppear { hasStarted = true }
    }
}

private struct BurstValues {
    var scale: CGFloat = 0.2
    var opacity: Double = 0
    var rise: CGFloat = 0
}

private struct PointsValues {
    var rise: CGFloat = 0
    var opacity: Double = 0
}

#Preview("Every word") {
    VStack(spacing: 8) {
        HStack {
            ComicBurstView(word: .pow)
            ComicBurstView(word: .bonk)
            ComicBurstView(word: .wham)
        }
        HStack {
            ComicBurstView(word: .ow)
            ComicBurstView(word: .clank)
            ComicBurstView(word: .boom)
            ComicBurstView(word: .miss)
        }
    }
    .padding()
    .background(Theme.grass)
}
