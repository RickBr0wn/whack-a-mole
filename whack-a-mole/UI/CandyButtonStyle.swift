import SwiftUI

nonisolated enum CandyButtonVariant: CaseIterable, Sendable {
    case primary
    case secondary
    case danger

    var fill: RGBColor {
        switch self {
        case .primary: Palette.grass
        case .secondary: Palette.mustard
        case .danger: Palette.tentRed
        }
    }

    var depth: RGBColor { fill.darkened(by: 0.35) }
}

nonisolated enum CandyButtonSize: CaseIterable, Sendable {
    case regular
    case large

    var fontSize: CGFloat { self == .large ? 30 : 20 }
    var horizontalPadding: CGFloat { self == .large ? 36 : 22 }
    var verticalPadding: CGFloat { self == .large ? 12 : 8 }
    var depth: CGFloat { self == .large ? 7 : 5 }
    var minWidth: CGFloat { self == .large ? 200 : 120 }
}

struct CandyButtonStyle: ButtonStyle {
    var variant: CandyButtonVariant = .primary
    var size: CandyButtonSize = .regular

    func makeBody(configuration: Configuration) -> some View {
        CandyButtonBody(configuration: configuration, variant: variant, size: size)
    }
}

private struct CandyButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let variant: CandyButtonVariant
    let size: CandyButtonSize

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let isPressed = configuration.isPressed
        configuration.label
            .scaledCarnivalFont(size.fontSize)
            .lineLimit(1)
            .fixedSize()
            .carnivalOutline(width: 2.5)
            .padding(.horizontal, size.horizontalPadding)
            .padding(.vertical, size.verticalPadding)
            .frame(minWidth: size.minWidth)
            .background { face }
            .overlay { Capsule().strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
            .background {
                Capsule()
                    .fill(Color(variant.depth))
                    .overlay { Capsule().strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
                    .offset(y: isPressed ? 0 : size.depth)
            }
            .offset(y: isPressed ? size.depth : 0)
            .padding(.bottom, size.depth)
            .opacity(isEnabled ? 1 : 0.5)
            .saturation(isEnabled ? 1 : 0.2)
            .animation(.spring(response: 0.18, dampingFraction: 0.55), value: isPressed)
            .sensoryFeedback(.selection, trigger: isPressed) { _, pressed in pressed }
            .modifier(PressClickSound(isPressed: isPressed))
            .contentShape(Capsule())
    }

    private var face: some View {
        Capsule()
            .fill(Color(variant.fill))
            .overlay(alignment: .top) {
                Capsule()
                    .fill(.white.opacity(0.3))
                    .frame(height: size.fontSize * 0.35)
                    .padding(.horizontal, size.horizontalPadding * 0.6)
                    .padding(.top, 5)
            }
    }
}

extension ButtonStyle where Self == CandyButtonStyle {
    static func candy(_ variant: CandyButtonVariant = .primary, size: CandyButtonSize = .regular) -> CandyButtonStyle {
        CandyButtonStyle(variant: variant, size: size)
    }
}

#Preview("Variants") {
    VStack(spacing: 20) {
        Button("PLAY") {}.buttonStyle(.candy(.primary, size: .large))
        HStack(spacing: 16) {
            Button("Retry") {}.buttonStyle(.candy(.primary))
            Button("Shop") {}.buttonStyle(.candy(.secondary))
            Button("Quit") {}.buttonStyle(.candy(.danger))
        }
        Button("Locked") {}.buttonStyle(.candy(.secondary)).disabled(true)
    }
    .padding(40)
    .background(Theme.sky)
}
