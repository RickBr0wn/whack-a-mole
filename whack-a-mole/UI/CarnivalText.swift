import SwiftUI

nonisolated enum OutlineGeometry {
    /// Points evenly spaced on a circle. Drawing the text once at each point,
    /// underneath the fill, produces a solid outline that stays rounded at any
    /// size, which `.stroke` cannot do for `Text`.
    static func offsets(radius: CGFloat, count: Int) -> [CGSize] {
        guard radius > 0, count > 0 else { return [] }
        return (0..<count).map { index in
            let angle = Double(index) / Double(count) * 2 * .pi
            return CGSize(width: cos(angle) * radius, height: sin(angle) * radius)
        }
    }

    static func sampleCount(forRadius radius: CGFloat) -> Int {
        max(8, Int((radius * 4).rounded(.up)))
    }
}

/// Draws `content` several times in `outline` around a small circle, then once
/// in `fill` on top. Works for any view, including a button's label.
struct CarnivalOutline: ViewModifier {
    let width: CGFloat
    var fill: Color = Theme.cream
    var outline: Color = Theme.outline

    func body(content: Content) -> some View {
        let offsets = OutlineGeometry.offsets(radius: width, count: OutlineGeometry.sampleCount(forRadius: width))
        ZStack {
            ForEach(offsets.indices, id: \.self) { index in
                content.foregroundStyle(outline).offset(offsets[index])
            }
            content.foregroundStyle(fill)
        }
        .padding(width)
    }
}

extension View {
    func carnivalOutline(width: CGFloat, fill: Color = Theme.cream, outline: Color = Theme.outline) -> some View {
        modifier(CarnivalOutline(width: width, fill: fill, outline: outline))
    }
}

struct CarnivalText: View {
    let text: String
    var size: CGFloat = 32
    var fill: Color = Theme.cream
    var outline: Color = Theme.outline
    var outlineWidth: CGFloat? = nil
    var shadowOffset: CGFloat? = nil

    init(
        _ text: String,
        size: CGFloat = 32,
        fill: Color = Theme.cream,
        outline: Color = Theme.outline,
        outlineWidth: CGFloat? = nil,
        shadowOffset: CGFloat? = nil
    ) {
        self.text = text
        self.size = size
        self.fill = fill
        self.outline = outline
        self.outlineWidth = outlineWidth
        self.shadowOffset = shadowOffset
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.carnivalTextCap) private var cap

    private var scaledSize: CGFloat { size * TextScale.factor(for: dynamicTypeSize, cap: cap) }
    private var resolvedOutlineWidth: CGFloat { outlineWidth ?? max(2, scaledSize * 0.09) }
    private var resolvedShadowOffset: CGFloat { shadowOffset ?? max(2, scaledSize * 0.07) }

    var body: some View {
        label
            .carnivalOutline(width: resolvedOutlineWidth, fill: fill, outline: outline)
            .shadow(color: outline.opacity(0.9), radius: 0, x: 0, y: resolvedShadowOffset)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }

    private var label: some View {
        Text(text)
            .font(.carnival(scaledSize))
            .monospacedDigit()
            .lineLimit(1)
            .fixedSize()
    }
}

#Preview("Sizes") {
    VStack(spacing: 16) {
        CarnivalText("WHACK-A-MOLE", size: 56, fill: Theme.mustard)
        CarnivalText("12,450", size: 40)
        CarnivalText("×3", size: 32, fill: Theme.warningText)
        CarnivalText("PERFECT!", size: 24, fill: Theme.gold)
        CarnivalText("Best 4,100", size: 16)
    }
    .padding(32)
    .background(Theme.sky)
}
