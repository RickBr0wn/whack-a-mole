import SwiftUI

/// The round clock: cream normally, red and thumping in the final ten seconds.
struct RoundTimerView: View {
    let display: RoundTimerDisplay
    var size: CGFloat = 26

    private var tint: Color {
        if display.isFrozen { return Theme.ice }
        return display.isUrgent ? Theme.tentRed : Theme.cream
    }

    var body: some View {
        HStack(spacing: size * 0.25) {
            ZStack {
                if display.isFrozen {
                    SnowflakeShape()
                        .stroke(Theme.outline, style: StrokeStyle(lineWidth: max(4, size * 0.24), lineCap: .round))
                    SnowflakeShape()
                        .stroke(Theme.ice, style: StrokeStyle(lineWidth: max(2, size * 0.11), lineCap: .round))
                } else {
                    StopwatchShape()
                        .fill(tint)
                        .overlay { StopwatchShape().stroke(Theme.outline, lineWidth: max(1.5, size * 0.07)) }
                }
            }
            .frame(width: size * 0.85, height: size * 0.95)
            .transition(.scale.combined(with: .opacity))
            CarnivalText(
                display.text,
                size: size,
                fill: tint,
                outlineWidth: max(1.5, size * 0.08)
            )
            .monospacedDigit()
        }
        .scaleEffect(1 + 0.18 * display.pulse)
        .animation(.easeOut(duration: 0.1), value: display.isUrgent)
        .animation(.spring(response: 0.3, dampingFraction: 0.55), value: display.isFrozen)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(display.isFrozen ? String(localized: "Time \(display.text), frozen") : String(localized: "Time \(display.text)"))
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

/// A six-armed snowflake with little branches on each arm.
struct SnowflakeShape: Shape {
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        var path = Path()
        for arm in 0..<6 {
            let angle = Double(arm) * .pi / 3 - .pi / 2
            let tip = CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))
            path.move(to: center)
            path.addLine(to: tip)
            let branchBase = CGPoint(x: center.x + radius * 0.55 * cos(angle), y: center.y + radius * 0.55 * sin(angle))
            for side in [-1.0, 1.0] {
                let branchAngle = angle + side * .pi / 4
                path.move(to: branchBase)
                path.addLine(to: CGPoint(x: branchBase.x + radius * 0.3 * cos(branchAngle), y: branchBase.y + radius * 0.3 * sin(branchAngle)))
            }
        }
        return path
    }
}

#Preview {
    VStack(spacing: 24) {
        RoundTimerView(display: RoundTimerDisplay(timeRemaining: 42.3, elapsed: 17.7))
        RoundTimerView(display: RoundTimerDisplay(timeRemaining: 7.95, elapsed: 52.05))
        RoundTimerView(display: RoundTimerDisplay(timeRemaining: 24.2, elapsed: 35.8, freezeRemaining: 2.1))
        RoundTimerView(display: RoundTimerDisplay(timeRemaining: nil, elapsed: 83))
    }
    .padding(40)
    .background(Theme.wood)
}
