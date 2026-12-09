import SwiftUI

/// A row of little burrow marks under the hearts; each escaped mole fills
/// one, and the last one blinks red as a warning.
struct EscapeMeterView: View {
    let meter: EscapeMeter
    var size: CGFloat = 15

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            CarnivalText(String(localized: "ESCAPES"), size: 13)
            pips
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(meter.escapes) of \(meter.perHeart) escapes before losing a heart")
    }

    private var pips: some View {
        HStack(spacing: size * 0.4) {
            ForEach(0..<meter.perHeart, id: \.self) { index in
                Circle()
                    .fill(index < meter.escapes ? Theme.tentRed : Theme.outline.opacity(0.3))
                    .overlay { Circle().strokeBorder(Theme.outline, lineWidth: max(1.5, size * 0.16)) }
                    .frame(width: size, height: size)
                    .scaleEffect(index < meter.escapes ? 1.1 : 1)
            }
        }
        .phaseAnimator(meter.isOneAway ? [false, true] : [false]) { content, flash in
            content.opacity(flash ? 0.45 : 1)
        } animation: { _ in .easeInOut(duration: 0.4) }
        .animation(.spring(response: 0.25, dampingFraction: 0.5), value: meter.escapes)
    }
}

#Preview {
    VStack(spacing: 16) {
        EscapeMeterView(meter: EscapeMeter(penalisedEscapes: 2, perHeart: 5))
        EscapeMeterView(meter: EscapeMeter(penalisedEscapes: 4, perHeart: 5))
    }
    .padding(30)
    .background(Theme.wood)
}
