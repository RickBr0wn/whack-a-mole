import SwiftUI

/// The left-hand sign: the score big and bold, the best beneath it, and the
/// multiplier and Fever badges when they're earned.
struct ScoreHUDView: View {
    let scoreViewModel: ScoreViewModel
    let fever: FeverDisplay

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            CarnivalText(String(localized: "SCORE"), size: 15, fill: Theme.mustard)
            CarnivalText(HUDFormatting.score(scoreViewModel.points), size: 34)
                .monospacedDigit()
                // A scale bump rather than .numericText: the rolling-digit
                // transition blurs every outline layer on the CPU, on every hit.
                .keyframeAnimator(initialValue: 1.0, trigger: scoreViewModel.points) { content, scale in
                    content.scaleEffect(scale, anchor: .leading)
                } keyframes: { _ in
                    SpringKeyframe(1.12, duration: 0.07)
                    SpringKeyframe(1, duration: 0.2)
                }
            if fever.isActive {
                FeverBadgeView(fever: fever, size: 18)
                    .transition(.scale(scale: 0.6, anchor: .leading).combined(with: .opacity))
            }
            HStack(spacing: 6) {
                IconView(icon: .star, size: 16)
                CarnivalText(String(localized: "BEST \(HUDFormatting.score(scoreViewModel.highScore))"), size: 15)
                    .monospacedDigit()
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: fever.isActive)
        .accessibilityElement(children: .combine)
    }
}

/// "×3" on a starburst that bounces whenever the tier changes.
struct MultiplierBadgeView: View {
    let multiplier: Int
    var size: CGFloat = 46

    var body: some View {
        let style = MultiplierBadgeStyle(multiplier: multiplier)
        ZStack {
            if style != .hidden {
                ZStack {
                    BurstShape(spikes: 10, innerRatio: 0.78)
                        .fill(Color(style.fill))
                        .overlay { BurstShape(spikes: 10, innerRatio: 0.78).stroke(Theme.outline, lineWidth: 2.5) }
                        .shadow(color: style.glows ? Theme.gold : .clear, radius: style.glows ? 8 : 0)
                    CarnivalText("×\(multiplier)", size: size * 0.42, outlineWidth: 2)
                }
                .transition(.scale.combined(with: .opacity))
            }
        }
        .frame(width: size, height: size)
        .keyframeAnimator(initialValue: 1.0, trigger: multiplier) { content, scale in
            content.scaleEffect(scale)
        } keyframes: { _ in
            SpringKeyframe(1.45, duration: 0.12)
            SpringKeyframe(0.9, duration: 0.12)
            SpringKeyframe(1.0, duration: 0.2)
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: style)
        .accessibilityLabel(style == .hidden ? "" : String(localized: "Times \(multiplier)"))
    }
}

/// The right-hand sign: time left and hearts.
struct RoundStatusHUDView: View {
    let timer: RoundTimerDisplay
    let hearts: Int
    var escapes: EscapeMeter?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            RoundTimerView(display: timer, size: 30)
            HeartsView(hearts: hearts, size: 24)
            if let escapes {
                EscapeMeterView(meter: escapes)
            }
        }
    }
}

/// A round candy button with an icon instead of a word.
struct IconCandyButton: View {
    let icon: CarnivalIcon
    var variant: CandyButtonVariant = .secondary
    var diameter: CGFloat = 52
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            IconView(icon: icon, size: diameter * 0.46)
        }
        .buttonStyle(CandyCircleButtonStyle(variant: variant, diameter: diameter))
        .accessibilityLabel(icon.accessibilityLabel)
    }
}

/// The candy button's look, as a circle that sinks when pressed.
struct CandyCircleButtonStyle: ButtonStyle {
    var variant: CandyButtonVariant = .secondary
    var diameter: CGFloat = 52

    private var depth: CGFloat { diameter * 0.1 }

    func makeBody(configuration: Configuration) -> some View {
        let isPressed = configuration.isPressed
        return configuration.label
            .modifier(PressClickSound(isPressed: isPressed))
            .frame(width: diameter, height: diameter)
            .background {
                Circle()
                    .fill(Color(variant.fill))
                    .overlay(alignment: .top) {
                        Ellipse()
                            .fill(.white.opacity(0.3))
                            .frame(width: diameter * 0.55, height: diameter * 0.2)
                            .padding(.top, diameter * 0.1)
                    }
            }
            .overlay { Circle().strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
            .background {
                Circle()
                    .fill(Color(variant.depth))
                    .overlay { Circle().strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
                    .offset(y: isPressed ? 0 : depth)
            }
            .offset(y: isPressed ? depth : 0)
            .padding(.bottom, depth)
            .animation(.spring(response: 0.18, dampingFraction: 0.55), value: isPressed)
            .sensoryFeedback(.selection, trigger: isPressed) { _, pressed in pressed }
            .contentShape(Circle())
    }
}

#Preview {
    HStack(alignment: .top, spacing: 24) {
        SignPanel {
            ScoreHUDView(scoreViewModel: .preview, fever: FeverDisplay(remaining: 5, duration: 8))
        }
        .fixedSize()
        .overlay(alignment: .topTrailing) {
            MultiplierBadgeView(multiplier: 3, size: 54).rotationEffect(.degrees(12)).offset(x: 16, y: -14)
        }
        SignPanel {
            RoundStatusHUDView(timer: RoundTimerDisplay(timeRemaining: 37, elapsed: 23), hearts: 2)
        }
        .fixedSize()
        IconCandyButton(icon: .pause) {}
    }
    .padding(40)
    .background(Theme.sky)
}
