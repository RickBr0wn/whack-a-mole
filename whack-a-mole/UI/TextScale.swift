import SwiftUI

/// How much bigger the player's Dynamic Type setting makes our text. The
/// design sizes are the floor: smaller settings don't shrink chunky arcade
/// lettering below what was laid out. Larger settings grow it, up to a cap
/// each screen chooses, because a landscape game has fixed room to grow into.
nonisolated enum TextScale {
    static func factor(for size: DynamicTypeSize, cap: DynamicTypeSize) -> CGFloat {
        multiplier(for: min(size, cap))
    }

    /// Roughly Apple's body-text steps, relative to the default (.large).
    static func multiplier(for size: DynamicTypeSize) -> CGFloat {
        switch size {
        case .xSmall, .small, .medium, .large: 1
        case .xLarge: 1.1
        case .xxLarge: 1.2
        case .xxxLarge: 1.3
        case .accessibility1: 1.45
        case .accessibility2: 1.6
        case .accessibility3: 1.75
        case .accessibility4: 1.9
        case .accessibility5: 2.05
        @unknown default: 1
        }
    }

    /// Menus, results and lists. Beyond 1.3x the results panel no longer fits
    /// a landscape phone, so accessibility sizes stop here.
    static let menuCap: DynamicTypeSize = .xxxLarge
    /// The in-game HUD shares the screen with the board, so it grows a little.
    static let hudCap: DynamicTypeSize = .xLarge
}

private struct CarnivalTextCapKey: EnvironmentKey {
    static let defaultValue: DynamicTypeSize = TextScale.menuCap
}

extension EnvironmentValues {
    var carnivalTextCap: DynamicTypeSize {
        get { self[CarnivalTextCapKey.self] }
        set { self[CarnivalTextCapKey.self] = newValue }
    }
}

extension View {
    /// The largest Dynamic Type size text in this view will follow.
    func carnivalTextCap(_ cap: DynamicTypeSize) -> some View {
        environment(\.carnivalTextCap, cap)
    }

    /// The rounded game font at `size`, scaled for Dynamic Type.
    func scaledCarnivalFont(_ size: CGFloat, weight: Font.Weight = .black) -> some View {
        modifier(ScaledCarnivalFont(size: size, weight: weight))
    }
}

private struct ScaledCarnivalFont: ViewModifier {
    let size: CGFloat
    let weight: Font.Weight

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.carnivalTextCap) private var cap

    func body(content: Content) -> some View {
        content.font(.system(size: size * TextScale.factor(for: dynamicTypeSize, cap: cap), weight: weight, design: .rounded))
    }
}
