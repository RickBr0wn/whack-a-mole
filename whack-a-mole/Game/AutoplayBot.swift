import Foundation

/// A simulated player that reacts to spawns with a human-ish delay. Used by the
/// debug autoplay mode for screenshots and by balance tests. It only ever plans
/// taps on moles; the caller must re-check the hole at tap time so a bomb that
/// later appears in the same hole is never hit.
struct AutoplayBot: Sendable {
    struct PlannedTap: Equatable, Sendable {
        let occupantID: UUID
        let position: GridPosition
        let time: TimeInterval
    }

    nonisolated struct Skill: Equatable, Sendable {
        var reactionRange: ClosedRange<TimeInterval> = 0.15...0.4
        var missChance: Double = 0.1
        var followUpDelay: TimeInterval = 0.12

        static let human = Skill()
        /// Never misses, so combos keep climbing into Fever: for profiling
        /// the busiest rounds.
        static let expert = Skill(reactionRange: 0.12...0.25, missChance: 0)
    }

    let skill: Skill
    private var generator: SeededGenerator
    private(set) var plannedTaps: [PlannedTap] = []

    init(skill: Skill = .human, generator: SeededGenerator) {
        self.skill = skill
        self.generator = generator
    }

    mutating func observe(_ events: [GameEvent], at time: TimeInterval) {
        for event in events {
            switch event {
            case .spawned(let id, let kind, let position) where kind != .bomb:
                guard Double.random(in: 0..<1, using: &generator) >= skill.missChance else { continue }
                let reaction = Double.random(in: skill.reactionRange, using: &generator)
                plannedTaps.append(PlannedTap(occupantID: id, position: position, time: time + reaction))
            case .cracked(let id, let position):
                plannedTaps.append(PlannedTap(occupantID: id, position: position, time: time + skill.followUpDelay))
            case .escaped(let id, _, _), .hit(let id, _, _, _):
                plannedTaps.removeAll { $0.occupantID == id }
            case .roundEnded:
                plannedTaps.removeAll()
            case .bossAppeared(let position, _), .bossHopped(_, let position):
                plannedTaps.removeAll { $0.occupantID == KingMoleModel.id }
                let reaction = Double.random(in: skill.reactionRange, using: &generator)
                plannedTaps.append(PlannedTap(occupantID: KingMoleModel.id, position: position, time: time + reaction))
            case .bossDefeated, .bossEscaped:
                plannedTaps.removeAll { $0.occupantID == KingMoleModel.id }
            case .spawned, .bombHit, .emptyTap, .comboChanged, .levelUp, .heartLost, .feverStarted, .feverEnded, .perfect, .bossHit:
                break
            }
        }
    }

    mutating func dueTaps(at time: TimeInterval) -> [PlannedTap] {
        let due = plannedTaps.filter { $0.time <= time }
        plannedTaps.removeAll { $0.time <= time }
        return due.sorted { $0.time < $1.time }
    }
}
