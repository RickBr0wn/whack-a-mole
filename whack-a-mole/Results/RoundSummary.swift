import Foundation

/// Why a round finished.
nonisolated enum RoundEndReason: Equatable, Sendable {
    case timeUp
    case outOfHearts
    case bossDefeated
    case bossEscaped
}

/// Running tallies for one round, kept by the engine as it plays.
nonisolated struct RoundStats: Equatable, Sendable {
    /// Taps that landed on something: a mole hit or a helmet cracked.
    var successfulTaps = 0
    /// Every tap that counted: successful ones plus empty holes and bombs.
    var totalTaps = 0
    var molesHit = 0
    var bestCombo = 0
    var perfects = 0
    var goldenHits = 0
    var accuracyBonus = 0
    var bossDefeated = false
    var fevers = 0
    var heartsLost = 0

    /// Whole-number accuracy, 0...100. No taps means 0, not 100: you can't be
    /// rewarded for precision you never showed.
    var accuracyPercent: Int {
        guard totalTaps > 0 else { return 0 }
        return Int((Double(successfulTaps) / Double(totalTaps) * 100).rounded(.down))
    }
}

/// Everything the results screen needs about a finished round.
nonisolated struct RoundSummary: Equatable, Sendable {
    let finalScore: Int
    let previousBest: Int
    let stats: RoundStats
    let endReason: RoundEndReason

    var isNewBest: Bool { finalScore > previousBest }

    var coinsEarned: Int {
        finalScore / GameConstants.pointsPerCoin + stats.goldenHits * GameConstants.coinsPerGoldenMole
    }
}

/// The scores needed for one, two and three stars.
nonisolated struct StarThresholds: Equatable, Sendable {
    let one: Int
    let two: Int
    let three: Int

    func stars(for score: Int) -> Int {
        [one, two, three].filter { score >= $0 }.count
    }

    /// The standard 60-second round. Across 30 seeded autoplay rounds (a
    /// skilled bot: 0.15-0.4s reactions, never taps a bomb) the median was
    /// about 30,000, so a strong player earns two stars and a great round three.
    static let standard = StarThresholds(one: 8_000, two: 20_000, three: 35_000)

    /// Endless has no clock, so a score here also measures how long you lasted.
    static let endless = StarThresholds(one: 15_000, two: 40_000, three: 80_000)
}
