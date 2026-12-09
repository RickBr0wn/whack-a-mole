import Foundation

/// What pops out of a hole.
nonisolated enum SpawnChoice: Equatable, Hashable, Sendable {
    case mole(MoleVariant)
    case bomb

    static let all: [SpawnChoice] = [.bomb, .mole(.golden), .mole(.ice), .mole(.helmet), .mole(.plain)]
}

/// Relative odds of each kind of spawn. Only the ratios matter: weights of
/// 3 and 1 mean the same as 75 and 25.
nonisolated struct SpawnWeights: Equatable, Sendable {
    var plain: Double
    var helmet: Double
    var golden: Double
    var ice: Double
    var bomb: Double

    func weight(of choice: SpawnChoice) -> Double {
        switch choice {
        case .bomb: bomb
        case .mole(.plain): plain
        case .mole(.helmet): helmet
        case .mole(.golden): golden
        case .mole(.ice): ice
        }
    }

    var total: Double { SpawnChoice.all.reduce(0) { $0 + weight(of: $1) } }

    func probability(of choice: SpawnChoice) -> Double {
        total > 0 ? weight(of: choice) / total : 0
    }

    /// The same odds with ice moles taken out, for rounds with no clock to freeze.
    var withoutIce: SpawnWeights {
        var copy = self
        copy.ice = 0
        return copy
    }

    /// Picks a spawn from a uniform roll in 0..<1.
    func choose(roll: Double) -> SpawnChoice {
        let total = total
        guard total > 0 else { return .mole(.plain) }
        var cumulative = 0.0
        for choice in SpawnChoice.all {
            cumulative += weight(of: choice) / total
            if roll < cumulative { return choice }
        }
        return .mole(.plain)
    }

    /// Odds given as shares of every spawn; whatever's left over is plain moles.
    static func shares(bomb: Double = 0, helmet: Double = 0, golden: Double = 0, ice: Double = 0) -> SpawnWeights {
        SpawnWeights(plain: max(0, 1 - bomb - helmet - golden - ice), helmet: helmet, golden: golden, ice: ice, bomb: bomb)
    }
}

/// One step of a difficulty curve: from `fromLevel` on, use these odds and
/// speed things up by these factors (relative to the round's base timings).
nonisolated struct SpawnStage: Equatable, Sendable {
    let fromLevel: Int
    let weights: SpawnWeights
    let intervalScale: Double
    let visibleScale: Double
}

/// A difficulty curve: which stage applies at each level.
nonisolated struct SpawnTable: Equatable, Sendable {
    let stages: [SpawnStage]

    init(stages: [SpawnStage]) {
        precondition(stages.first?.fromLevel == 1, "A spawn table must start at level 1")
        self.stages = stages.sorted { $0.fromLevel < $1.fromLevel }
    }

    func stage(forLevel level: Int) -> SpawnStage {
        stages.last { $0.fromLevel <= level } ?? stages[0]
    }

    /// The same odds and timings at every level.
    static func uniform(_ weights: SpawnWeights) -> SpawnTable {
        SpawnTable(stages: [SpawnStage(fromLevel: 1, weights: weights, intervalScale: 1, visibleScale: 1)])
    }

    /// A 60-second round levels up every 15s, so it plays through levels 1-4.
    /// Level 1 is a warm-up of mostly plain moles; bombs and helmets ramp up
    /// from there. Bonus moles hold steady so they stay a treat.
    static let classic = SpawnTable(stages: [
        SpawnStage(fromLevel: 1, weights: SpawnWeights(plain: 76, helmet: 8, golden: 3, ice: 5, bomb: 8), intervalScale: 1.0, visibleScale: 1.0),
        SpawnStage(fromLevel: 2, weights: SpawnWeights(plain: 62, helmet: 14, golden: 4, ice: 5, bomb: 15), intervalScale: 0.85, visibleScale: 0.87),
        SpawnStage(fromLevel: 3, weights: SpawnWeights(plain: 50, helmet: 18, golden: 5, ice: 5, bomb: 22), intervalScale: 0.72, visibleScale: 0.75),
        SpawnStage(fromLevel: 4, weights: SpawnWeights(plain: 42, helmet: 20, golden: 5, ice: 5, bomb: 28), intervalScale: 0.62, visibleScale: 0.65),
        SpawnStage(fromLevel: 5, weights: SpawnWeights(plain: 38, helmet: 20, golden: 5, ice: 5, bomb: 32), intervalScale: 0.55, visibleScale: 0.57),
    ])

    /// Endless keeps climbing past where a timed round stops, toward a hard
    /// ceiling where you're surviving rather than scoring.
    static let endless = SpawnTable(stages: classic.stages + [
        SpawnStage(fromLevel: 7, weights: SpawnWeights(plain: 34, helmet: 22, golden: 5, ice: 0, bomb: 39), intervalScale: 0.48, visibleScale: 0.5),
        SpawnStage(fromLevel: 10, weights: SpawnWeights(plain: 30, helmet: 24, golden: 6, ice: 0, bomb: 40), intervalScale: 0.4, visibleScale: 0.42),
    ])
}

/// Decides what spawns next and how fast, from a table and the round's state.
nonisolated struct SpawnDirector: Equatable, Sendable {
    let table: SpawnTable
    let baseSpawnInterval: TimeInterval
    let baseVisibleDuration: TimeInterval

    func weights(atLevel level: Int, isTimed: Bool) -> SpawnWeights {
        let weights = table.stage(forLevel: level).weights
        return isTimed ? weights : weights.withoutIce
    }

    func choose(atLevel level: Int, isTimed: Bool, using generator: inout some RandomNumberGenerator) -> SpawnChoice {
        weights(atLevel: level, isTimed: isTimed).choose(roll: Double.random(in: 0..<1, using: &generator))
    }

    func difficulty(atLevel level: Int) -> DifficultyModel {
        let stage = table.stage(forLevel: level)
        return DifficultyModel(
            level: level,
            spawnInterval: max(GameConstants.minimumSpawnInterval, baseSpawnInterval * stage.intervalScale),
            visibleDuration: max(GameConstants.minimumMoleVisibleDuration, baseVisibleDuration * stage.visibleScale)
        )
    }
}
