import Foundation

/// A hammer the player can own and swing. Each one changes the look, the
/// sound of a hit and the colour of the stars it knocks loose; none of them
/// changes the score, so the shop never sells an advantage.
nonisolated enum HammerStyle: String, CaseIterable, Identifiable, Sendable {
    case wooden
    case squeakyToy
    case fryingPan
    case rubberChicken
    case golden

    var id: String { rawValue }

    var name: String {
        switch self {
        case .wooden: String(localized: "Carnival Mallet")
        case .squeakyToy: String(localized: "Squeaky Toy")
        case .fryingPan: String(localized: "Frying Pan")
        case .rubberChicken: String(localized: "Rubber Chicken")
        case .golden: String(localized: "Golden Mallet")
        }
    }

    /// In coins. A 60-second round earns roughly 150 to 400.
    var price: Int {
        switch self {
        case .wooden: 0
        case .squeakyToy: 800
        case .fryingPan: 1_200
        case .rubberChicken: 1_500
        case .golden: 3_000
        }
    }

    /// The first cue is the one pitched up by the combo.
    var hitCues: [SoundCue] {
        switch self {
        case .wooden: [.hit]
        case .squeakyToy: [.toySqueak]
        case .fryingPan: [.panClang]
        case .rubberChicken: [.chickenSquawk]
        case .golden: [.hit, .coinClink]
        }
    }

    /// Fills for the stars a hit throws up.
    var starPalette: [RGBColor] {
        switch self {
        case .wooden: [Palette.gold, Palette.mustard, Palette.cream]
        case .squeakyToy: [Palette.toyPink, Palette.toyBlue, Palette.cream]
        case .fryingPan: [Palette.cream, RGBColor(red: 0.78, green: 0.8, blue: 0.84), Palette.mustard]
        case .rubberChicken: [Palette.mustard, Palette.cream, Palette.tentRed]
        case .golden: [Palette.gold, Palette.cream, Palette.gold]
        }
    }
}

/// The hammers in shop order, and lookup by saved id.
nonisolated enum HammerCatalog {
    static let all = HammerStyle.allCases
    static let starter = HammerStyle.wooden

    /// A saved id from an older or newer build that this one doesn't know
    /// falls back to the starter rather than failing.
    static func style(id: String) -> HammerStyle {
        HammerStyle(rawValue: id) ?? starter
    }
}
