import Foundation

/// The kinds of mole, and everything about them that changes the rules.
nonisolated enum MoleVariant: Equatable, Hashable, Sendable, CaseIterable {
    case plain
    case helmet
    case golden

    var kind: OccupantKind {
        switch self {
        case .plain: .mole
        case .helmet: .hatMole
        case .golden: .goldenMole
        }
    }

    var basePoints: Int {
        switch self {
        case .plain: GameConstants.basePointsPerHit
        case .helmet: GameConstants.helmetMolePoints
        case .golden: GameConstants.goldenMolePoints
        }
    }

    var hitsToDefeat: Int { self == .helmet ? 2 : 1 }

    /// A bonus mole getting away is a missed chance, not a mistake, so it
    /// doesn't cost the combo.
    var breaksComboOnEscape: Bool { self != .golden }

    /// How long it stays up, given how long ordinary moles stay up right now.
    func visibleDuration(standard: TimeInterval) -> TimeInterval {
        self == .golden ? GameConstants.goldenMoleVisibleDuration : standard
    }
}
