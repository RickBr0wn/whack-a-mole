import Foundation

nonisolated enum HUDFormatting {
    /// Scores read better grouped: 12,450 rather than 12450.
    static func score(_ points: Int, locale: Locale = .current) -> String {
        points.formatted(.number.grouping(.automatic).locale(locale))
    }
}

/// How the multiplier badge looks at each tier. ×1 isn't a bonus, so it's hidden.
nonisolated enum MultiplierBadgeStyle: Equatable, Sendable {
    case hidden
    case warm
    case hot
    case blazing

    init(multiplier: Int) {
        switch multiplier {
        case ...1: self = .hidden
        case 2: self = .warm
        case 3: self = .hot
        default: self = .blazing
        }
    }

    var fill: RGBColor {
        switch self {
        case .hidden, .warm: Palette.mustard
        case .hot: Palette.tentRed
        case .blazing: Palette.gold
        }
    }

    var glows: Bool { self == .blazing }
}
