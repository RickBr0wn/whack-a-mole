import Foundation

/// Where a round's randomness comes from.
nonisolated enum SeedSource: Equatable, Sendable {
    /// A fresh seed every round.
    case random
    /// The same seed every time, for tests and debug replays.
    case fixed(UInt64)
    /// One seed per UTC calendar day, so every player gets the same Daily
    /// Challenge and it doesn't change if they relaunch.
    case day(DailyDate)

    func makeGenerator() -> SeededGenerator {
        switch self {
        case .random: .randomlySeeded()
        case .fixed(let seed): SeededGenerator(seed: seed)
        case .day(let date): SeededGenerator(seed: date.seed)
        }
    }
}

/// A calendar day in UTC, the unit the Daily Challenge changes on.
nonisolated struct DailyDate: Equatable, Hashable, Sendable, Codable {
    let year: Int
    let month: Int
    let day: Int

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    init(_ date: Date) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year!, month: parts.month!, day: parts.day!)
    }

    /// Built only from the date's numbers, never `hashValue`, which Swift
    /// randomises per launch and would give a different challenge each time.
    var seed: UInt64 {
        var mixer = SeededGenerator(seed: UInt64(year * 10_000 + month * 100 + day) ^ 0xDA11_C4A1_1E46_E5ED)
        return mixer.next()
    }
}

/// Everything that makes one mode play differently from another.
nonisolated struct ModeRules: Equatable, Sendable {
    let mode: GameMode
    /// nil means untimed: the round lasts until the hearts run out.
    let roundDuration: TimeInterval?
    let startingHearts: Int
    /// Every this-many escaped moles costs a heart; nil means escapes are free.
    let escapesPerHeart: Int?
    let spawnTable: SpawnTable
    let levelUpInterval: TimeInterval
    let seedSource: SeedSource
    var startingLevel = 1
    var spawnIntervalScale = 1.0
    var gridColumns = GameConstants.gridColumns
    var gridRows = GameConstants.gridRows
    /// Hits the King Mole needs at the end of the round; nil means no boss.
    var bossHits: Int?
    var thresholds: StarThresholds = .standard
    /// Which Classic stage this is, if any; stars are recorded against it.
    var stage: Int?

    static let classic = ModeRules(
        mode: .classic,
        roundDuration: GameConstants.roundDuration,
        startingHearts: GameConstants.startingHearts,
        escapesPerHeart: nil,
        spawnTable: .classic,
        levelUpInterval: GameConstants.levelUpInterval,
        seedSource: .random
    )

    static let endless = ModeRules(
        mode: .endless,
        roundDuration: nil,
        startingHearts: GameConstants.startingHearts,
        escapesPerHeart: 5,
        spawnTable: .endless,
        levelUpInterval: 20,
        seedSource: .random,
        thresholds: .endless
    )

    static func classic(stage: ClassicStage) -> ModeRules {
        var rules = ModeRules.classic
        rules.startingLevel = stage.startingLevel
        rules.spawnIntervalScale = stage.spawnIntervalScale
        rules.thresholds = stage.thresholds
        rules.stage = stage.number
        rules.gridColumns = stage.columns
        rules.bossHits = stage.hasBoss ? GameConstants.bossHits : nil
        return rules
    }

    static func daily(_ date: DailyDate) -> ModeRules {
        let twist = DailyTwist.of(date)
        return ModeRules(
            mode: .daily,
            roundDuration: GameConstants.roundDuration,
            startingHearts: GameConstants.startingHearts,
            escapesPerHeart: nil,
            spawnTable: twist.apply(to: .classic),
            levelUpInterval: GameConstants.levelUpInterval,
            seedSource: .day(date),
            spawnIntervalScale: twist.spawnIntervalScale
        )
    }

    static func rules(for mode: GameMode, on date: Date = .now) -> ModeRules {
        switch mode {
        case .classic: .classic
        case .endless: .endless
        case .daily: .daily(DailyDate(date))
        }
    }

    var configuration: GameEngine.Configuration {
        var configuration = GameEngine.Configuration.standard
        configuration.roundDuration = roundDuration
        configuration.startingHearts = startingHearts
        configuration.escapesPerHeart = escapesPerHeart
        configuration.spawnTable = spawnTable
        configuration.levelUpInterval = levelUpInterval
        configuration.startingLevel = startingLevel
        configuration.spawnInterval *= spawnIntervalScale
        configuration.gridColumns = gridColumns
        configuration.gridRows = gridRows
        configuration.bossHits = bossHits
        if case .day = seedSource {
            configuration.replaysSameRound = true
        }
        return configuration
    }

    func makeGenerator() -> SeededGenerator {
        seedSource.makeGenerator()
    }
}
