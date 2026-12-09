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
}

/// Fur and belly colours for a mole.
nonisolated struct MoleCoat: Equatable, Sendable {
    let fur: RGBColor
    let belly: RGBColor

    static let brown = MoleCoat(fur: Palette.moleFur, belly: Palette.moleBelly)
    static let gold = MoleCoat(fur: Palette.goldFur, belly: Palette.goldBelly)
}

extension MoleVariant {
    var coat: MoleCoat { self == .golden ? .gold : .brown }
}
