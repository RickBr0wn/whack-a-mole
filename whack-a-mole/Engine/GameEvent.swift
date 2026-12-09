import Foundation

nonisolated enum OccupantKind: Equatable, Sendable {
    case mole
    case hatMole
    case goldenMole
    case iceMole
    case bomb
}

/// Everything observable that happened during one engine step. The engine
/// returns these instead of calling audio, haptics or UI directly, so effects
/// can subscribe without the rules knowing they exist.
nonisolated enum GameEvent: Equatable, Sendable {
    case spawned(id: UUID, kind: OccupantKind, position: GridPosition)
    case cracked(id: UUID, position: GridPosition)
    case hit(id: UUID, kind: OccupantKind, position: GridPosition, points: Int)
    case escaped(id: UUID, kind: OccupantKind, position: GridPosition)
    case bombHit(id: UUID, position: GridPosition)
    case heartLost(remaining: Int)
    case perfect(id: UUID, position: GridPosition, bonus: Int)
    case emptyTap(position: GridPosition)
    case comboChanged(from: Int, to: Int)
    case levelUp(level: Int)
    case roundEnded(finalScore: Int)
    case feverStarted(duration: TimeInterval)
    case feverEnded
    case bossAppeared(position: GridPosition, hits: Int)
    case bossHit(position: GridPosition, remaining: Int)
    case bossHopped(from: GridPosition, to: GridPosition)
    case bossDefeated(position: GridPosition, bonus: Int)
    case bossEscaped(position: GridPosition)

    var position: GridPosition? {
        switch self {
        case .spawned(_, _, let position),
             .cracked(_, let position),
             .hit(_, _, let position, _),
             .escaped(_, _, let position),
             .bombHit(_, let position),
             .emptyTap(let position),
             .perfect(_, let position, _),
             .bossAppeared(let position, _),
             .bossHit(let position, _),
             .bossHopped(_, let position),
             .bossDefeated(let position, _),
             .bossEscaped(let position):
            position
        case .comboChanged, .levelUp, .roundEnded, .heartLost, .feverStarted, .feverEnded:
            nil
        }
    }

    var isComboBreak: Bool {
        if case .comboChanged(let from, let to) = self {
            return from > 0 && to == 0
        }
        return false
    }
}
