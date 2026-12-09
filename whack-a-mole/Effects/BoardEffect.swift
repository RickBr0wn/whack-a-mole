import Foundation

/// Something on the board worth a visual effect, derived from `GameEvent`s.
nonisolated struct BoardEffect: Identifiable, Equatable, Sendable {
    let id: Int
    let burst: ParticleBurst
    let position: GridPosition

    /// Which burst (if any) a game event should produce.
    static func burst(for event: GameEvent) -> (ParticleBurst, GridPosition)? {
        switch event {
        case .hit(_, .goldenMole, let position, _):
            (.coins, position)
        case .hit(_, .iceMole, let position, _):
            (.frost, position)
        case .hit(_, _, let position, _), .cracked(_, let position):
            (.hit, position)
        case .emptyTap(let position):
            (.miss, position)
        case .bombHit(_, let position):
            (.explosion, position)
        case .bossHit(let position, _):
            (.hit, position)
        case .bossDefeated(let position, _):
            (.coins, position)
        case .spawned, .escaped, .comboChanged, .levelUp, .roundEnded, .heartLost, .feverStarted, .feverEnded, .perfect,
             .bossAppeared, .bossHopped, .bossEscaped:
            nil
        }
    }
}

/// The last few board effects, numbered in order, so the view can play every
/// effect from a frame even when several arrive at once.
nonisolated struct BoardEffectLog: Equatable, Sendable {
    static let capacity = 8

    private(set) var effects: [BoardEffect] = []
    private var nextID = 0

    mutating func record(_ events: [GameEvent], reducingMotion: Bool = false) {
        for event in events {
            guard let (burst, position) = BoardEffect.burst(for: event) else { continue }
            if reducingMotion, burst.isLarge { continue }
            effects.append(BoardEffect(id: nextID, burst: burst, position: position))
            nextID += 1
        }
        if effects.count > Self.capacity {
            effects.removeFirst(effects.count - Self.capacity)
        }
    }

    func effects(after id: Int?) -> [BoardEffect] {
        guard let id else { return effects }
        return effects.filter { $0.id > id }
    }
}
