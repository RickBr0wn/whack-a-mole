import Foundation

nonisolated enum GameMode: String, Codable, CodingKeyRepresentable, CaseIterable, Sendable {
    case classic
    case endless
    case daily
}

/// Everything the game remembers about the player. Saved as JSON; every
/// field decodes with a default, so adding fields later never breaks an
/// older save.
nonisolated struct Profile: Codable, Equatable, Sendable {
    static let currentVersion = 1
    static let starterHammer = "wooden"

    var version = Profile.currentVersion
    var coins = 0
    var bestScores: [GameMode: Int] = [:]
    var stageStars: [Int: Int] = [:]
    var ownedHammers: Set<String> = [Profile.starterHammer]
    var equippedHammer = Profile.starterHammer
    var settings = Settings()
    var stats = Stats()
    var achievements: Set<String> = []
    var daily = DailyRecord()

    nonisolated struct Settings: Codable, Equatable, Sendable {
        var musicVolume = 1.0
        var effectsVolume = 1.0
        var hapticsEnabled = true
        var reduceMotion = false
        var isMuted = false

        init() {}

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            let defaults = Settings()
            musicVolume = try container.decodeIfPresent(Double.self, forKey: .musicVolume) ?? defaults.musicVolume
            effectsVolume = try container.decodeIfPresent(Double.self, forKey: .effectsVolume) ?? defaults.effectsVolume
            hapticsEnabled = try container.decodeIfPresent(Bool.self, forKey: .hapticsEnabled) ?? defaults.hapticsEnabled
            reduceMotion = try container.decodeIfPresent(Bool.self, forKey: .reduceMotion) ?? defaults.reduceMotion
            isMuted = try container.decodeIfPresent(Bool.self, forKey: .isMuted) ?? defaults.isMuted
        }
    }

    nonisolated struct Stats: Codable, Equatable, Sendable {
        var roundsPlayed = 0
        var molesWhacked = 0
        var goldenMolesHit = 0
        var perfects = 0
        var bestCombo = 0

        init() {}

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            roundsPlayed = try container.decodeIfPresent(Int.self, forKey: .roundsPlayed) ?? 0
            molesWhacked = try container.decodeIfPresent(Int.self, forKey: .molesWhacked) ?? 0
            goldenMolesHit = try container.decodeIfPresent(Int.self, forKey: .goldenMolesHit) ?? 0
            perfects = try container.decodeIfPresent(Int.self, forKey: .perfects) ?? 0
            bestCombo = try container.decodeIfPresent(Int.self, forKey: .bestCombo) ?? 0
        }
    }

    init() {}

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = Profile()
        version = try container.decodeIfPresent(Int.self, forKey: .version) ?? 1
        coins = try container.decodeIfPresent(Int.self, forKey: .coins) ?? defaults.coins
        bestScores = try container.decodeIfPresent([GameMode: Int].self, forKey: .bestScores) ?? defaults.bestScores
        stageStars = try container.decodeIfPresent([Int: Int].self, forKey: .stageStars) ?? defaults.stageStars
        ownedHammers = try container.decodeIfPresent(Set<String>.self, forKey: .ownedHammers) ?? defaults.ownedHammers
        equippedHammer = try container.decodeIfPresent(String.self, forKey: .equippedHammer) ?? defaults.equippedHammer
        settings = try container.decodeIfPresent(Settings.self, forKey: .settings) ?? defaults.settings
        stats = try container.decodeIfPresent(Stats.self, forKey: .stats) ?? defaults.stats
        achievements = try container.decodeIfPresent(Set<String>.self, forKey: .achievements) ?? defaults.achievements
        daily = try container.decodeIfPresent(DailyRecord.self, forKey: .daily) ?? defaults.daily
    }

    func best(for mode: GameMode) -> Int {
        bestScores[mode] ?? 0
    }

    mutating func recordBest(_ score: Int, for mode: GameMode) {
        bestScores[mode] = max(best(for: mode), score)
    }

    /// Keeps the best stars ever earned on a stage.
    mutating func recordStageStars(_ earned: Int, stage: Int) {
        stageStars[stage] = max(stageStars[stage] ?? 0, min(3, earned))
    }

    mutating func recordRound(_ summary: RoundSummary, mode: GameMode) {
        recordBest(summary.finalScore, for: mode)
        coins += summary.coinsEarned
        stats.roundsPlayed += 1
        stats.molesWhacked += summary.stats.molesHit
        stats.goldenMolesHit += summary.stats.goldenHits
        stats.perfects += summary.stats.perfects
        stats.bestCombo = max(stats.bestCombo, summary.stats.bestCombo)
    }
}
