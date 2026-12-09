import SwiftUI

/// A carnival mallet drawn in its impact pose: a red barrel head standing
/// upright on the left, handle running right to the pivot. `angle` rotates it
/// back about the pivot (positive raises the head); `squash` flattens the head
/// on contact.
struct HammerView: View {
    var style: HammerStyle = .wooden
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
                .frame(width: size * 0.34, height: size * 0.48)
                .scaleEffect(x: 1 / max(squash, 0.1).squareRoot(), y: squash, anchor: .bottom)
                .position(x: size * Self.impactPoint.x, y: size * (Self.impactPoint.y - 0.24))
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(angle), anchor: Self.pivot)
    }

    private var handleColor: Color {
        switch style {
        case .wooden: Theme.wood
        case .squeakyToy: Color(Palette.toyBlue)
        case .fryingPan: Color(Palette.panIron)
        case .rubberChicken: Theme.mustard
        case .golden: Theme.woodDark
        }
    }

    private var handle: some View {
        Capsule()
            .fill(handleColor)
            .overlay {
                Capsule().fill(Theme.cream.opacity(0.35)).frame(height: size * 0.025).offset(y: -size * 0.015)
            }
            .overlay(alignment: .trailing) {
                if style == .fryingPan {
                    Capsule().fill(Theme.wood).frame(width: size * 0.26)
                }
            }
            .overlay { Capsule().stroke(Theme.outline, lineWidth: line) }
            .frame(width: size * 0.66, height: size * 0.1)
            .rotationEffect(.degrees(-6))
            .position(x: size * 0.64, y: size * 0.55)
    }

    @ViewBuilder
    private var head: some View {
        switch style {
        case .wooden: mallet(body: Theme.tentRed, bands: Theme.cream, sparkle: false)
        case .golden: mallet(body: Theme.gold, bands: Theme.mustard, sparkle: true)
        case .squeakyToy: squeakyHead
        case .fryingPan: panHead
        case .rubberChicken: chickenHead
        }
    }

    private func mallet(body: Color, bands: Color, sparkle: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.06, style: .continuous)
        return ZStack {
            shape.fill(body)
            VStack(spacing: size * 0.13) {
                Rectangle().fill(bands).frame(height: size * 0.05)
                Rectangle().fill(bands).frame(height: size * 0.05)
            }
            Rectangle()
                .fill(.white.opacity(sparkle ? 0.45 : 0.25))
                .frame(width: size * 0.05)
                .offset(x: -size * 0.08)
        }
        .clipShape(shape)
        .overlay { shape.stroke(Theme.outline, lineWidth: line) }
        .overlay(alignment: .topTrailing) {
            if sparkle {
                StarShape()
                    .fill(.white)
                    .overlay { StarShape().stroke(Theme.outline, lineWidth: line * 0.5) }
                    .frame(width: size * 0.12, height: size * 0.12)
                    .offset(x: size * 0.05, y: -size * 0.04)
            }
        }
        .shadow(color: sparkle ? Theme.gold.opacity(0.8) : .clear, radius: sparkle ? size * 0.05 : 0)
    }

    /// A pink toy hammer with fat blue rubber caps and a pleated middle.
    private var squeakyHead: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.12, style: .continuous)
        let cap = Capsule()
        return ZStack {
            shape.fill(Color(Palette.toyPink))
                .padding(.vertical, size * 0.05)
            VStack(spacing: size * 0.035) {
                ForEach(0..<3, id: \.self) { _ in
                    Capsule().fill(Theme.outline.opacity(0.25)).frame(width: size * 0.22, height: size * 0.015)
                }
            }
            VStack {
                cap.fill(Color(Palette.toyBlue)).overlay { cap.stroke(Theme.outline, lineWidth: line) }.frame(height: size * 0.12)
                Spacer()
                cap.fill(Color(Palette.toyBlue)).overlay { cap.stroke(Theme.outline, lineWidth: line) }.frame(height: size * 0.12)
            }
        }
        .overlay { shape.stroke(Theme.outline, lineWidth: line).padding(.vertical, size * 0.05) }
    }

    /// A cast-iron pan seen edge-on to the mole: the face that does the work.
    private var panHead: some View {
        ZStack {
            Ellipse().fill(Color(Palette.panIron))
            Ellipse().fill(Color(Palette.panIron).opacity(0.6)).overlay { Ellipse().fill(.white.opacity(0.12)) }.padding(size * 0.04)
            Ellipse()
                .fill(.white.opacity(0.35))
                .frame(width: size * 0.05, height: size * 0.16)
                .offset(x: -size * 0.08, y: -size * 0.06)
        }
        .overlay { Ellipse().stroke(Theme.outline, lineWidth: line) }
        .frame(width: size * 0.4, height: size * 0.46)
        .offset(x: -size * 0.02)
    }

    /// A rubber chicken held by the neck: yellow body, red comb, open beak.
    private var chickenHead: some View {
        ZStack {
            Ellipse().fill(Theme.mustard)
                .overlay { Ellipse().fill(Theme.cream.opacity(0.35)).padding(size * 0.06).offset(x: size * 0.03) }
                .overlay { Ellipse().stroke(Theme.outline, lineWidth: line) }
            HStack(spacing: -size * 0.02) {
                ForEach(0..<3, id: \.self) { _ in
                    Circle().fill(Theme.tentRed).overlay { Circle().stroke(Theme.outline, lineWidth: line * 0.7) }
                        .frame(width: size * 0.08, height: size * 0.08)
                }
            }
            .offset(y: -size * 0.25)
            BeakShape()
                .fill(Color(Palette.mustard).opacity(1))
                .overlay { BeakShape().fill(Theme.tentRed.opacity(0.55)) }
                .overlay { BeakShape().stroke(Theme.outline, lineWidth: line * 0.8) }
                .frame(width: size * 0.12, height: size * 0.1)
                .offset(x: -size * 0.15, y: -size * 0.1)
            Circle().fill(Theme.outline).frame(width: size * 0.045, height: size * 0.045)
                .offset(x: -size * 0.07, y: -size * 0.13)
        }
        .frame(width: size * 0.3, height: size * 0.48)
    }
}

/// An open beak pointing left.
private struct BeakShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.midY - rect.height * 0.15))
        path.addLine(to: CGPoint(x: rect.maxX * 0.7, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.1, y: rect.midY + rect.height * 0.25))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// One swing: plays `HammerSwingCurve` once on appear and ends invisible.
struct HammerSwingView: View {
    var style: HammerStyle = .wooden
    let size: CGFloat

    @State private var hasStarted = false

    var body: some View {
        Color.clear
            .frame(width: size, height: size)
            .keyframeAnimator(initialValue: HammerSwingValues(), trigger: hasStarted) { content, value in
                content.overlay {
                    HammerView(style: style, angle: value.angle, squash: value.squash, size: size)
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

#Preview("Every hammer") {
    HStack(spacing: 20) {
        ForEach(HammerCatalog.all) { style in
            HammerView(style: style, size: 110)
        }
    }
    .padding(30)
    .background(Theme.grass)
}
