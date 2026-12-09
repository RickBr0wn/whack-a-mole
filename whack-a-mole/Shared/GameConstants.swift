import Foundation

enum GameConstants {
    nonisolated static let gridColumns: Int = 3
    nonisolated static let gridRows: Int = 3

    nonisolated static let defaultMoleVisibleDuration: TimeInterval = 1.5
    nonisolated static let defaultBombVisibleDuration: TimeInterval = 2.0
    nonisolated static let bombRiseDuration: TimeInterval = 0.25
    nonisolated static let startingHearts = 3
    /// How long an exploded bomb stays on the board before clearing.
    nonisolated static let bombExplodedDisplayDuration: TimeInterval = 0.6
    /// Game time freezes briefly on impact so blows feel weighty.
    nonisolated static let hitStopOnHit: TimeInterval = 0.05
    nonisolated static let hitStopOnBomb: TimeInterval = 0.12
    nonisolated static let defaultSpawnInterval: TimeInterval = 1.0
    nonisolated static let moleHitDisplayDuration: TimeInterval = 0.3

    nonisolated static let basePointsPerHit: Int = 100
    nonisolated static let helmetMolePoints: Int = 250
    nonisolated static let goldenMolePoints: Int = 500
    nonisolated static let goldenMoleVisibleDuration: TimeInterval = 0.6
    nonisolated static let iceMolePoints: Int = 150
    nonisolated static let iceMoleVisibleDuration: TimeInterval = 1.0
    nonisolated static let iceMoleFreezeDuration: TimeInterval = 3
    /// Every this many hits in a row sets off (or tops up) Fever.
    nonisolated static let feverComboStep: Int = 15
    nonisolated static let feverDuration: TimeInterval = 8
    nonisolated static let feverPointsMultiplier: Int = 2
    nonisolated static let accuracyBonusPerPercent: Int = 10
    nonisolated static let pointsPerCoin: Int = 100
    nonisolated static let coinsPerGoldenMole: Int = 5
    /// A hit this soon after a mole appears is a Perfect, worth a flat bonus.
    nonisolated static let perfectWindow: TimeInterval = 0.25
    nonisolated static let perfectBonus: Int = 50

    nonisolated static let minimumSpawnInterval: TimeInterval = 0.3
    nonisolated static let minimumMoleVisibleDuration: TimeInterval = 0.5

    nonisolated static let levelUpInterval: TimeInterval = 15
    nonisolated static let roundDuration: TimeInterval = 60
    nonisolated static let bossHits = 10
    nonisolated static let bossDuration: TimeInterval = 15
    nonisolated static let bossHopInterval: TimeInterval = 1.2
    nonisolated static let bossBonus = 2_000
    /// The last stretch of a round, when the timer turns red and pulses.
    nonisolated static let urgentTimeRemaining: TimeInterval = 10

    nonisolated static let loadingScreenDuration: TimeInterval = 1.5
}
