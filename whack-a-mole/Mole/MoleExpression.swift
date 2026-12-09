import Foundation

nonisolated enum MoleExpression: CaseIterable, Sendable {
    case idle
    case surprised
    case hit
    case dazed
}

nonisolated enum MoleHeadgear: Equatable, Sendable {
    case none
    case hardHat
    case armyHelmet(dented: Bool)
    case snowCap
}

/// Fur and belly colours for a mole.
nonisolated struct MoleCoat: Equatable, Sendable {
    let fur: RGBColor
    let belly: RGBColor

    static let brown = MoleCoat(fur: Palette.moleFur, belly: Palette.moleBelly)
    static let gold = MoleCoat(fur: Palette.goldFur, belly: Palette.goldBelly)
    static let ice = MoleCoat(fur: Palette.iceFur, belly: Palette.iceBelly)
    /// The King: deep chocolate fur with a cream belly, so the gold crown pops.
    static let royal = MoleCoat(fur: RGBColor(red: 0.6, green: 0.4, blue: 0.27), belly: RGBColor(red: 0.96, green: 0.86, blue: 0.68))
}

extension MoleVariant {
    var coat: MoleCoat {
        switch self {
        case .plain, .helmet: .brown
        case .golden: .gold
        case .ice: .ice
        }
    }
}
