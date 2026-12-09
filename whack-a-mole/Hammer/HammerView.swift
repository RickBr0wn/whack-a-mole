import SwiftUI

/// A carnival mallet drawn in its impact pose: a red barrel head standing
/// upright on the left, handle running right to the pivot. `angle` rotates it
/// back about the pivot (positive raises the head); `squash` flattens the head
/// on contact.
struct HammerView: View {
    var angle: Double = 0
    var squash: Double = 1
    var size: CGFloat = 100

    /// Where the head's striking face sits within the frame, as a fraction of
    /// `size`; the view is positioned so this lands on the tap point.
    static let impactPoint = CGPoint(x: 0.22, y: 0.68)
    static let pivot = UnitPoint(x: 0.95, y: 0.6)

    private var line: CGFloat { max(1.5, size * 0.03) }

    var body: some View {
        ZStack {
            handle
            head
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(angle), anchor: Self.pivot)
    }

    private var handle: some View {
        Capsule()
            .fill(Theme.wood)
            .overlay {
                Capsule().fill(Theme.cream.opacity(0.35)).frame(height: size * 0.025).offset(y: -size * 0.015)
            }
            .overlay { Capsule().stroke(Theme.outline, lineWidth: line) }
            .frame(width: size * 0.66, height: size * 0.1)
            .rotationEffect(.degrees(-6))
            .position(x: size * 0.64, y: size * 0.55)
    }

    private var head: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.06, style: .continuous)
        let stretch = 1 / max(squash, 0.1).squareRoot()
        return ZStack {
            shape.fill(Theme.tentRed)
            VStack(spacing: size * 0.13) {
                Rectangle().fill(Theme.cream).frame(height: size * 0.05)
                Rectangle().fill(Theme.cream).frame(height: size * 0.05)
            }
            Rectangle()
                .fill(.white.opacity(0.25))
                .frame(width: size * 0.05)
                .offset(x: -size * 0.08)
        }
        .clipShape(shape)
        .overlay { shape.stroke(Theme.outline, lineWidth: line) }
        .frame(width: size * 0.34, height: size * 0.48)
        .scaleEffect(x: stretch, y: squash, anchor: .bottom)
        .position(x: size * Self.impactPoint.x, y: size * (Self.impactPoint.y - 0.24))
    }
}

/// One swing: plays `HammerSwingCurve` once on appear and ends invisible.
struct HammerSwingView: View {
    let size: CGFloat

    @State private var hasStarted = false

    var body: some View {
        Color.clear
            .frame(width: size, height: size)
            .keyframeAnimator(initialValue: HammerSwingValues(), trigger: hasStarted) { content, value in
                content.overlay {
                    HammerView(angle: value.angle, squash: value.squash, size: size)
                        .opacity(value.opacity)
                }
            } keyframes: { _ in
                KeyframeTrack(\.angle) {
                    for pose in HammerSwingCurve.poses {
                        CubicKeyframe(pose.angle, duration: pose.duration)
                    }
                }
                KeyframeTrack(\.squash) {
                    for pose in HammerSwingCurve.poses {
                        CubicKeyframe(pose.squash, duration: pose.duration)
                    }
                }
                KeyframeTrack(\.opacity) {
                    for pose in HammerSwingCurve.poses {
                        LinearKeyframe(pose.opacity, duration: pose.duration)
                    }
                }
            }
            .onAppear { hasStarted = true }
    }
}

private struct HammerSwingValues {
    var angle: Double = HammerSwingCurve.raisedAngle
    var squash: Double = 1
    var opacity: Double = 1
}

/// Fires `action` with the touch location the moment a finger lands, rather
/// than when it lifts, so a whack feels instant.
struct TapDownModifier: ViewModifier {
    let action: (CGPoint) -> Void

    @State private var isTouching = false

    func body(content: Content) -> some View {
        content.gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    guard !isTouching else { return }
                    isTouching = true
                    action(value.startLocation)
                }
                .onEnded { _ in isTouching = false }
        )
    }
}

extension View {
    func onTapDown(perform action: @escaping (CGPoint) -> Void) -> some View {
        modifier(TapDownModifier(action: action))
    }
}

#Preview("Swing poses") {
    HStack(spacing: 30) {
        HammerView(angle: HammerSwingCurve.raisedAngle, size: 120)
        HammerView(size: 120)
        HammerView(squash: 0.72, size: 120)
    }
    .padding(40)
    .background(Theme.grass)
}
