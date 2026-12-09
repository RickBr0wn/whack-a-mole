import Foundation

/// One of Classic's ten stages: how hard it starts and what each star needs.
nonisolated struct ClassicStage: Equatable, Sendable, Identifiable {
    let number: Int
    let thresholds: StarThresholds
    /// The difficulty level the round opens at; it still climbs every 15s.
    let startingLevel: Int
    /// Multiplies the gap between spawns, so later stages are busier.
    let spawnIntervalScale: Double
    /// Holes per row; the board widens to four from stage 4.
    let columns: Int

    static let wideBoardFromStage = 4
    static let bossStages: Set<Int> = [5, 10]

    var hasBoss: Bool { Self.bossStages.contains(number) }

    var id: Int { number }

    var rules: ModeRules { .classic(stage: self) }
}

nonisolated enum StageCatalog {
    static let count = 10

    /// Thresholds rise with the difficulty so a star means the same effort on
    /// every stage: stage 1 is 5k/12k/22k, stage 10 is 14k/30k/49k.
    static let stages: [ClassicStage] = (1...count).map { number in
        ClassicStage(
            number: number,
            thresholds: StarThresholds(one: 4_000 + 1_000 * number, two: 10_000 + 2_000 * number, three: 19_000 + 3_000 * number),
            startingLevel: 1 + (number - 1) / 3,
            spawnIntervalScale: 1 - 0.025 * Double(number - 1),
            columns: number >= ClassicStage.wideBoardFromStage ? 4 : GameConstants.gridColumns
        )
    }

    static func stage(_ number: Int) -> ClassicStage? {
        stages.first { $0.number == number }
    }
}

/// What the player has earned on the stage map, and what that unlocks.
nonisolated struct StageProgress: Equatable, Sendable {
    let stars: [Int: Int]

    init(stars: [Int: Int] = [:]) {
        self.stars = stars
    }

    func stars(for stage: Int) -> Int {
        min(3, max(0, stars[stage] ?? 0))
    }

    /// Stage 1 is always open; every other stage needs a star on the one before.
    func isUnlocked(_ stage: Int) -> Bool {
        guard (1...StageCatalog.count).contains(stage) else { return false }
        return stage == 1 || stars(for: stage - 1) >= 1
    }

    var totalStars: Int {
        (1...StageCatalog.count).map(stars(for:)).reduce(0, +)
    }

    var maxStars: Int { StageCatalog.count * 3 }

    /// Where the map points the player: the first unlocked stage without a
    /// star, or the last unlocked one once everything open is cleared.
    var currentStage: Int {
        let unlocked = (1...StageCatalog.count).filter(isUnlocked)
        return unlocked.first { stars(for: $0) == 0 } ?? unlocked.last ?? 1
    }
}
