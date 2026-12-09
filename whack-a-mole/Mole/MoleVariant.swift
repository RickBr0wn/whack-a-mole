import Foundation

/// The kinds of mole, and everything about them that changes the rules.
nonisolated enum MoleVariant: Equatable, Hashable, Sendable, CaseIterable {
    case plain
    case helmet
    case golden
    case ice

    var kind: OccupantKind {
        switch self {
        case .plain: .mole
        case .helmet: .hatMole
        case .golden: .goldenMole
        case .ice: .iceMole
        }
    }

    var basePoints: Int {
        switch self {
        case .plain: GameConstants.basePointsPerHit
        case .helmet: GameConstants.helmetMolePoints
        case .golden: GameConstants.goldenMolePoints
        case .ice: GameConstants.iceMolePoints
        }
    }

    var hitsToDefeat: Int { self == .helmet ? 2 : 1 }

    /// A bonus mole getting away is a missed chance, not a mistake, so it
    /// doesn't cost the combo.
    var breaksComboOnEscape: Bool { self != .golden && self != .ice }

    /// Seconds a hit adds to the round clock's freeze.
    var freezesRoundClock: TimeInterval { self == .ice ? GameConstants.iceMoleFreezeDuration : 0 }

    /// How long it stays up, given how long ordinary moles stay up right now.
    func visibleDuration(standard: TimeInterval) -> TimeInterval {
        switch self {
        case .plain, .helmet: standard
        case .golden: GameConstants.goldenMoleVisibleDuration
        case .ice: GameConstants.iceMoleVisibleDuration
        }
    }
}
