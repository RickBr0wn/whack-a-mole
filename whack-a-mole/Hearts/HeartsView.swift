import SwiftUI

/// A row of hearts: full ones in red, lost ones as empty outlines. When a
/// heart is lost it cracks in two and the halves tumble away.
struct HeartsView: View {
    let hearts: Int
    var total: Int = GameConstants.startingHearts
    var size: CGFloat = 26

    var body: some View {
        HStack(spacing: size * 0.25) {
            ForEach(0..<total, id: \.self) { index in
                HeartSlot(isFull: index < hearts, size: size)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(hearts) of \(total) hearts")
    }
}

private struct HeartSlot: View {
    let isFull: Bool
    let size: CGFloat

    @State private var breakCount = 0

    var body: some View {
        ZStack {
            HeartShape()
                .fill(Theme.outline.opacity(0.35))
                .overlay { HeartShape().stroke(Theme.outline, lineWidth: max(1.5, size * 0.08)) }
                .opacity(isFull ? 0 : 1)

            if isFull {
                FullHeart(size: size)
            } else if breakCount > 0 {
                BreakingHeart(size: size).id(breakCount)
            }
        }
        .frame(width: size, height: size)
        .onChange(of: isFull) { wasFull, nowFull in
            if wasFull && !nowFull { breakCount += 1 }
        }
    }
}

private struct FullHeart: View {
    let size: CGFloat

    var body: some View {
        HeartShape()
            .fill(Theme.tentRed)
            .overlay {
                Circle()
                    .fill(.white.opacity(0.5))
                    .frame(width: size * 0.18)
                    .offset(x: -size * 0.2, y: -size * 0.16)
            }
            .overlay { HeartShape().stroke(Theme.outline, lineWidth: max(1.5, size * 0.08)) }
    }
}

/// A heart split along its crack, the halves pushed apart by `spread`,
/// turned outward by `spin` degrees and dropped by `drop`.
struct BrokenHeartView: View {
    let size: CGFloat
    var spread: CGFloat = 0
    var spin: Double = 0
    var drop: CGFloat = 0

    var body: some View {
        ZStack {
            half(.left)
            half(.right)
        }
        .frame(width: size, height: size)
    }

    private func half(_ side: HeartHalfShape.Side) -> some View {
        let direction: CGFloat = side == .left ? -1 : 1
        return FullHeart(size: size)
            .clipShape(HeartHalfShape(side: side))
            .rotationEffect(.degrees(spin * direction), anchor: .bottom)
            .offset(x: spread * direction, y: drop)
    }
}

/// Plays a heart breaking once: it cracks, the halves part, then tumble away.
private struct BreakingHeart: View {
    let size: CGFloat

    @State private var hasStarted = false

    var body: some View {
        Color.clear
            .frame(width: size, height: size)
            .keyframeAnimator(initialValue: BreakValues(), trigger: hasStarted) { content, value in
                content.overlay {
                    BrokenHeartView(size: size, spread: value.spread, spin: value.spin, drop: value.drop)
                        .opacity(value.opacity)
                }
            } keyframes: { _ in
                KeyframeTrack(\.spread) {
                    CubicKeyframe(size * 0.06, duration: 0.12)
                    CubicKeyframe(size * 0.4, duration: 0.5)
                }
                KeyframeTrack(\.spin) {
                    CubicKeyframe(8, duration: 0.12)
                    CubicKeyframe(40, duration: 0.5)
                }
                KeyframeTrack(\.drop) {
                    LinearKeyframe(0, duration: 0.15)
                    CubicKeyframe(size * 1.6, duration: 0.47)
                }
                KeyframeTrack(\.opacity) {
                    LinearKeyframe(1, duration: 0.35)
                    LinearKeyframe(0, duration: 0.27)
                }
            }
            .onAppear { hasStarted = true }
    }
}

private struct BreakValues {
    var spread: CGFloat = 0
    var spin: Double = 0
    var drop: CGFloat = 0
    var opacity: Double = 1
}

/// One side of a heart, cut down the middle along a zigzag.
struct HeartHalfShape: Shape {
    enum Side { case left, right }

    let side: Side

    func path(in rect: CGRect) -> Path {
        let crack = HeartCrack.points(in: rect)
        let edgeX = side == .left ? rect.minX - rect.width : rect.maxX + rect.width
        var path = Path()
        path.move(to: CGPoint(x: edgeX, y: rect.minY - rect.height))
        for point in crack {
            path.addLine(to: point)
        }
        path.addLine(to: CGPoint(x: edgeX, y: rect.maxY + rect.height))
        path.closeSubpath()
        return path
    }
}

nonisolated enum HeartCrack {
    /// A zigzag from the top of the heart's cleft to its point.
    static func points(in rect: CGRect) -> [CGPoint] {
        let offsets: [(x: CGFloat, y: CGFloat)] = [(0, -1), (0, 0.22), (-0.08, 0.4), (0.07, 0.56), (-0.05, 0.72), (0, 2)]
        return offsets.map { CGPoint(x: rect.midX + rect.width * $0.x, y: rect.minY + rect.height * $0.y) }
    }
}

#Preview {
    @Previewable @State var hearts = 3
    VStack(spacing: 30) {
        HeartsView(hearts: hearts, size: 44)
        Button("Lose a heart") { hearts = hearts == 0 ? 3 : hearts - 1 }
            .buttonStyle(.candy(.danger))
    }
    .padding(40)
    .background(Theme.wood)
}
