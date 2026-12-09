import SwiftUI

/// The round clock: cream normally, red and thumping in the final ten seconds.
struct RoundTimerView: View {
    let display: RoundTimerDisplay
    var size: CGFloat = 26

    var body: some View {
        HStack(spacing: size * 0.25) {
            StopwatchShape()
                .fill(display.isUrgent ? Theme.tentRed : Theme.cream)
                .overlay { StopwatchShape().stroke(Theme.outline, lineWidth: max(1.5, size * 0.07)) }
                .frame(width: size * 0.85, height: size * 0.95)
            CarnivalText(
                display.text,
                size: size,
                fill: display.isUrgent ? Theme.tentRed : Theme.cream,
                outlineWidth: max(1.5, size * 0.08)
            )
            .monospacedDigit()
        }
        .scaleEffect(1 + 0.18 * display.pulse)
        .animation(.easeOut(duration: 0.1), value: display.isUrgent)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Time \(display.text)")
    }
}

/// A round stopwatch with a crown button on top.
struct StopwatchShape: Shape {
    func path(in rect: CGRect) -> Path {
        let dialSize = min(rect.width, rect.height * 0.84)
        let dial = CGRect(x: rect.midX - dialSize / 2, y: rect.maxY - dialSize, width: dialSize, height: dialSize)
        var path = Path(ellipseIn: dial)
        let crown = CGRect(x: rect.midX - dialSize * 0.12, y: rect.minY, width: dialSize * 0.24, height: rect.height - dialSize + dialSize * 0.08)
        path.addRoundedRect(in: crown, cornerSize: CGSize(width: dialSize * 0.05, height: dialSize * 0.05))
        var hand = Path()
        hand.move(to: CGPoint(x: dial.midX, y: dial.midY))
        hand.addLine(to: CGPoint(x: dial.midX, y: dial.minY + dialSize * 0.2))
        hand.addLine(to: CGPoint(x: dial.midX + dialSize * 0.05, y: dial.midY))
        hand.closeSubpath()
        return path.union(crown == .zero ? Path() : Path(roundedRect: crown, cornerRadius: dialSize * 0.05)).subtracting(hand)
    }
}

#Preview {
    VStack(spacing: 24) {
        RoundTimerView(display: RoundTimerDisplay(timeRemaining: 42.3, elapsed: 17.7))
        RoundTimerView(display: RoundTimerDisplay(timeRemaining: 7.95, elapsed: 52.05))
        RoundTimerView(display: RoundTimerDisplay(timeRemaining: nil, elapsed: 83))
    }
    .padding(40)
    .background(Theme.wood)
}
