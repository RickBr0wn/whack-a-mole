import SwiftUI

/// The big "3, 2, 1, WHACK!" over the board. Each beat slams in oversized,
/// settles, then fades just before the next one.
struct CountdownOverlayView: View {
    let beat: CountdownBeat
    let progress: Double

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size.height * (beat == .whack ? 0.26 : 0.42)
            ZStack {
                if beat == .whack {
                    BurstShape(spikes: 14, innerRatio: 0.74)
                        .fill(Theme.tentRed)
                        .overlay { BurstShape(spikes: 14, innerRatio: 0.74).stroke(Theme.outline, lineWidth: Theme.outlineWidth) }
                        .frame(width: size * 3.6, height: size * 2.2)
                        .rotationEffect(.degrees(-4))
                }
                CarnivalText(beat.text, size: size, fill: beat == .whack ? Theme.gold : Theme.cream)
                    .rotationEffect(.degrees(beat == .whack ? -6 : 0))
            }
            .compositingGroup()
            .scaleEffect(CountdownMotion.scale(progress: progress))
            .opacity(CountdownMotion.opacity(progress: progress))
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .background(Theme.outline.opacity(beat == .whack ? 0 : 0.25))
        .allowsHitTesting(false)
        .sensoryFeedback(.impact(weight: beat == .whack ? .heavy : .medium), trigger: beat)
        .accessibilityLabel(beat.text)
    }
}

nonisolated enum CountdownMotion {
    /// Slams in at 1.8x and springs down to 1x over the first quarter of the beat.
    static func scale(progress: Double) -> Double {
        let settle = min(1, max(0, progress / 0.25))
        let eased = 1 - pow(1 - settle, 3)
        return 1.8 - 0.8 * eased
    }

    /// Fully visible until the last fifth of the beat, then fades out.
    static func opacity(progress: Double) -> Double {
        guard progress > 0.8 else { return 1 }
        return max(0, 1 - (progress - 0.8) / 0.2)
    }
}

#Preview("3") {
    CountdownOverlayView(beat: .number(3), progress: 0.4)
        .background(Theme.grass)
}

#Preview("WHACK!") {
    CountdownOverlayView(beat: .whack, progress: 0.4)
        .background(Theme.grass)
}
