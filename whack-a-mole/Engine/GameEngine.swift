import Foundation

/// The complete rules of a round as a value type. Time only moves when
/// `advance(by:)` is called and randomness only comes from the injected
/// `SeededGenerator`, so a given seed plus a given sequence of calls always
/// produces the same round.
struct GameEngine: Sendable {
    nonisolated struct Configuration: Equatable, Sendable {
        var spawnInterval: TimeInterval = GameConstants.defaultSpawnInterval
        var spawnTable: SpawnTable = .classic
        var gridColumns: Int = GameConstants.gridColumns
        var gridRows: Int = GameConstants.gridRows
        var levelUpInterval: TimeInterval = GameConstants.levelUpInterval
        var moleHitDisplayDuration: TimeInterval = GameConstants.moleHitDisplayDuration
        var bombVisibleDuration: TimeInterval = GameConstants.defaultBombVisibleDuration
        /// How soon after appearing a hit counts as Perfect; 0 turns Perfects off.
        var perfectWindow: TimeInterval = GameConstants.perfectWindow
        /// Length of a round; nil for an untimed round that only ends when the hearts run out.
        var roundDuration: TimeInterval? = GameConstants.roundDuration
        /// Points per accuracy percent added when a round ends; 0 turns the bonus off.
        var accuracyBonusPerPercent: Int = GameConstants.accuracyBonusPerPercent
        var startingHearts: Int = GameConstants.startingHearts
        /// Every this-many escaped moles costs a heart; nil means escapes are free.
        var escapesPerHeart: Int?
        /// The difficulty level a round opens at.
        var startingLevel: Int = 1
        /// Hits the King Mole needs once the clock runs out; nil means no boss.
        var bossHits: Int?
        var bossDuration: TimeInterval = GameConstants.bossDuration
        var bossHopInterval: TimeInterval = GameConstants.bossHopInterval
        var bossBonus: Int = GameConstants.bossBonus
        /// Every start replays the same spawns, so retries of a Daily
        /// Challenge are the same round everyone else gets.
        var replaysSameRound = false

        static let standard = Configuration()

        var spawnDirector: SpawnDirector {
            SpawnDirector(
                table: spawnTable,
                baseSpawnInterval: spawnInterval,
                baseVisibleDuration: GameConstants.defaultMoleVisibleDuration
            )
        }
    }

    let configuration: Configuration
    private(set) var state: GameState = .idle
    private(set) var moles: [MoleModel] = []
    private(set) var bombs: [BombModel] = []
    private(set) var elapsedTime: TimeInterval = 0
    /// Game time still to be swallowed by the current hit-stop.
    private(set) var hitStopRemaining: TimeInterval = 0
    private(set) var hearts = GameConstants.startingHearts
    /// Time left on the round clock, or nil for an untimed round.
    private(set) var roundTimeRemaining: TimeInterval?
    /// While above zero the round clock stands still.
    private(set) var roundFreezeRemaining: TimeInterval = 0
    private(set) var feverRemaining: TimeInterval = 0
    private(set) var stats = RoundStats()
    private(set) var endReason: RoundEndReason?
    /// Escapes that count toward the escape penalty this round.
    private(set) var penalisedEscapes = 0
    private(set) var boss: KingMoleModel?
    /// Time left to beat the boss, while it's up.
    private(set) var bossTimeRemaining: TimeInterval?
    private var hasFoughtBoss = false
    private var highScoreAtStart = 0
    var isFeverActive: Bool { feverRemaining > 0 }
    private(set) var difficulty: DifficultyModel
    private(set) var score: ScoreModel

    private var generator: SeededGenerator
    private let startingGenerator: SeededGenerator
    private var timeUntilNextSpawn: TimeInterval
    private var nextLevelUpTime: TimeInterval
    private var remainingLifetimes: [UUID: TimeInterval] = [:]

    init(
        configuration: Configuration = .standard,
        generator: SeededGenerator = .randomlySeeded(),
        highScore: Int = 0
    ) {
        self.configuration = configuration
        self.generator = generator
        self.startingGenerator = generator
        self.difficulty = configuration.spawnDirector.difficulty(atLevel: configuration.startingLevel)
        self.score = ScoreModel(highScore: highScore)
        self.timeUntilNextSpawn = configuration.spawnInterval
        self.nextLevelUpTime = configuration.levelUpInterval
        self.hearts = configuration.startingHearts
    }

    var level: Int { difficulty.level }

    /// The current odds of each kind of spawn.
    var spawnWeights: SpawnWeights {
        configuration.spawnDirector.weights(atLevel: difficulty.level, isTimed: roundTimeRemaining != nil)
    }

    var allPositions: [GridPosition] {
        (0..<configuration.gridRows).flatMap { row in
            (0..<configuration.gridColumns).map { column in GridPosition(column: column, row: row) }
        }
    }

    var freePositions: [GridPosition] {
        let occupied = Set(moles.map(\.position) + bombs.map(\.position))
        return allPositions.filter { !occupied.contains($0) }
    }

    // MARK: - Lifecycle

    mutating func start() {
        guard state != .playing else { return }
        if configuration.replaysSameRound {
            generator = startingGenerator
        }
        resetBoard()
        score = ScoreModel(highScore: score.highScore)
        hearts = configuration.startingHearts
        penalisedEscapes = 0
        state = .playing
    }

    mutating func stop() {
        resetBoard()
        state = .idle
    }

    private mutating func resetBoard() {
        moles.removeAll()
        bombs.removeAll()
        remainingLifetimes.removeAll()
        elapsedTime = 0
        hitStopRemaining = 0
        roundTimeRemaining = configuration.roundDuration
        roundFreezeRemaining = 0
        feverRemaining = 0
        stats = RoundStats()
        endReason = nil
        boss = nil
        bossTimeRemaining = nil
        hasFoughtBoss = false
        highScoreAtStart = score.highScore
        difficulty = configuration.spawnDirector.difficulty(atLevel: configuration.startingLevel)
        timeUntilNextSpawn = configuration.spawnInterval
        nextLevelUpTime = configuration.levelUpInterval
    }

    // MARK: - Time

    /// Long steps are split into slices no longer than `maxStep` so spawning and
    /// expiry interleave exactly as they would in real time. Without this, one
    /// big step would spawn every pending occupant before any could expire.
    mutating func advance(by seconds: TimeInterval) -> [GameEvent] {
        var events: [GameEvent] = []
        var remaining = seconds
        if state == .playing {
            let frozen = min(remaining, hitStopRemaining)
            hitStopRemaining -= frozen
            remaining -= frozen
        }
        while remaining > 0, state == .playing {
            let slice = min(remaining, Self.maxStep)
            events += step(by: slice)
            remaining -= slice
        }
        return events
    }

    static let maxStep: TimeInterval = 0.05

    private mutating func step(by seconds: TimeInterval) -> [GameEvent] {
        var events: [GameEvent] = []

        elapsedTime += seconds
        if boss != nil {
            return tickFever(by: seconds) + stepBoss(by: seconds)
        }
        if let remaining = roundTimeRemaining {
            let frozen = min(roundFreezeRemaining, seconds)
            roundFreezeRemaining -= frozen
            let updated = remaining - (seconds - frozen)
            roundTimeRemaining = max(0, updated)
            if updated <= 1e-9 {
                roundTimeRemaining = 0
                if let hits = configuration.bossHits, !hasFoughtBoss {
                    return startBoss(hits: hits)
                }
                return endRound(.timeUp)
            }
        }
        events += tickFever(by: seconds)
        while elapsedTime + 1e-9 >= nextLevelUpTime {
            difficulty = configuration.spawnDirector.difficulty(atLevel: difficulty.level + 1)
            nextLevelUpTime += configuration.levelUpInterval
            events.append(.levelUp(level: difficulty.level))
        }

        events += expireOccupants(after: seconds)
        if hearts == 0 {
            return events + endRound(.outOfHearts)
        }

        timeUntilNextSpawn -= seconds
        while timeUntilNextSpawn <= 0 {
            events += spawnRandomOccupant()
            timeUntilNextSpawn += difficulty.spawnInterval
        }

        return events
    }

    private mutating func tickFever(by seconds: TimeInterval) -> [GameEvent] {
        guard feverRemaining > 0 else { return [] }
        feverRemaining -= seconds
        guard feverRemaining <= 1e-9 else { return [] }
        feverRemaining = 0
        return [.feverEnded]
    }

    // MARK: - King Mole

    /// Clears the board (everything left up slips away, without penalty) and
    /// brings the King up for the finale.
    private mutating func startBoss(hits: Int) -> [GameEvent] {
        hasFoughtBoss = true
        var events: [GameEvent] = moles.map { .escaped(id: $0.id, kind: $0.kind, position: $0.position) }
            + bombs.map { .escaped(id: $0.id, kind: .bomb, position: $0.position) }
        moles.removeAll()
        bombs.removeAll()
        remainingLifetimes.removeAll()
        let position = allPositions.randomElement(using: &generator) ?? GridPosition(column: 0, row: 0)
        boss = KingMoleModel(position: position, hitsRemaining: hits, maxHits: hits, timeUntilHop: configuration.bossHopInterval)
        bossTimeRemaining = configuration.bossDuration
        events.append(.bossAppeared(position: position, hits: hits))
        return events
    }

    private mutating func stepBoss(by seconds: TimeInterval) -> [GameEvent] {
        guard var king = boss, let remaining = bossTimeRemaining else { return [] }
        let updated = remaining - seconds
        if updated <= 1e-9 {
            bossTimeRemaining = 0
            boss = nil
            return [.bossEscaped(position: king.position)] + endRound(.bossEscaped)
        }
        bossTimeRemaining = updated
        king.timeUntilHop -= seconds
        boss = king
        guard king.timeUntilHop <= 1e-9 else { return [] }
        return hopBoss()
    }

    private mutating func hopBoss() -> [GameEvent] {
        guard var king = boss else { return [] }
        let from = king.position
        let choices = allPositions.filter { $0 != from }
        king.position = choices.randomElement(using: &generator) ?? from
        king.timeUntilHop = configuration.bossHopInterval
        boss = king
        return [.bossHopped(from: from, to: king.position)]
    }

    private mutating func whackBoss(at position: GridPosition) -> [GameEvent] {
        guard var king = boss else { return [] }
        guard position == king.position else {
            return [.emptyTap(position: position)] + registerScore(hit: false)
        }
        king.hitsRemaining -= 1
        boss = king
        var events: [GameEvent] = [.bossHit(position: position, remaining: king.hitsRemaining)]
        events += registerScore(hit: true)
        guard king.hitsRemaining <= 0 else { return events + hopBoss() }
        boss = nil
        bossTimeRemaining = nil
        stats.bossDefeated = true
        score = score.adding(bonus: configuration.bossBonus)
        events.append(.bossDefeated(position: position, bonus: configuration.bossBonus))
        return events + endRound(.bossDefeated)
    }

    private mutating func expireOccupants(after seconds: TimeInterval) -> [GameEvent] {
        var events: [GameEvent] = []
        let occupantIDs = moles.map(\.id) + bombs.map(\.id)

        for id in occupantIDs {
            guard let remaining = remainingLifetimes[id] else { continue }
            let updated = remaining - seconds
            if updated > 0 {
                remainingLifetimes[id] = updated
            } else {
                remainingLifetimes[id] = nil
                events += expire(id: id)
            }
        }
        return events
    }

    private mutating func expire(id: UUID) -> [GameEvent] {
        if let index = moles.firstIndex(where: { $0.id == id }) {
            let mole = moles.remove(at: index)
            guard !mole.isHit else { return [] }
            let escaped = GameEvent.escaped(id: id, kind: mole.kind, position: mole.position)
            guard mole.variant.breaksComboOnEscape else { return [escaped] }
            return [escaped] + penaliseEscape() + registerScore(hit: false)
        }
        if let index = bombs.firstIndex(where: { $0.id == id }) {
            let bomb = bombs.remove(at: index)
            guard !bomb.isExploded else { return [] }
            return [.escaped(id: id, kind: .bomb, position: bomb.position)]
        }
        return []
    }

    // MARK: - Spawning

    private mutating func spawnRandomOccupant() -> [GameEvent] {
        guard let position = freePositions.randomElement(using: &generator) else { return [] }
        let choice = configuration.spawnDirector.choose(
            atLevel: difficulty.level,
            isTimed: roundTimeRemaining != nil,
            using: &generator
        )
        switch choice {
        case .bomb: return spawnBomb(at: position)
        case .mole(let variant): return spawnMole(at: position, variant: variant)
        }
    }

    @discardableResult
    mutating func spawnMole(at position: GridPosition, wearsHat: Bool = false) -> [GameEvent] {
        spawnMole(at: position, variant: wearsHat ? .helmet : .plain)
    }

    @discardableResult
    mutating func spawnMole(at position: GridPosition, variant: MoleVariant) -> [GameEvent] {
        guard freePositions.contains(position) else { return [] }
        let mole = MoleModel(
            id: UUID(using: &generator),
            position: position,
            variant: variant,
            visibleDuration: variant.visibleDuration(standard: difficulty.visibleDuration)
        )
        moles.append(mole)
        remainingLifetimes[mole.id] = mole.visibleDuration
        return [.spawned(id: mole.id, kind: mole.kind, position: position)]
    }

    @discardableResult
    mutating func spawnBomb(at position: GridPosition) -> [GameEvent] {
        guard freePositions.contains(position) else { return [] }
        let bomb = BombModel(
            id: UUID(using: &generator),
            position: position,
            visibleDuration: configuration.bombVisibleDuration
        )
        bombs.append(bomb)
        remainingLifetimes[bomb.id] = bomb.visibleDuration
        return [.spawned(id: bomb.id, kind: .bomb, position: position)]
    }

    // MARK: - Input

    mutating func tap(at position: GridPosition) -> [GameEvent] {
        var events = resolveTap(at: position)
        recordTap(events)
        if state == .playing, hearts == 0 {
            events += endRound(.outOfHearts)
        }
        hitStopRemaining = max(hitStopRemaining, HitStop.duration(for: events))
        return events
    }

    private mutating func resolveTap(at position: GridPosition) -> [GameEvent] {
        guard state == .playing else { return [] }
        if boss != nil {
            return whackBoss(at: position)
        }
        if let index = moles.firstIndex(where: { $0.position == position }) {
            return whackMole(at: index)
        }
        if let index = bombs.firstIndex(where: { $0.position == position }) {
            return detonateBomb(at: index)
        }
        return [.emptyTap(position: position)] + registerScore(hit: false)
    }

    private mutating func whackMole(at index: Int) -> [GameEvent] {
        let mole = moles[index]
        guard !mole.isHit else { return [] }

        if mole.wearsHat, !mole.isCracked {
            moles[index].isCracked = true
            return [.cracked(id: mole.id, position: mole.position)]
        }

        let isPerfect = isWithinPerfectWindow(mole)
        moles[index].isHit = true
        remainingLifetimes[mole.id] = configuration.moleHitDisplayDuration
        let pointsBefore = score.points
        let basePoints = mole.variant.basePoints
        let comboEvents = registerScore(hit: true, basePoints: basePoints)
        if roundTimeRemaining != nil {
            roundFreezeRemaining += mole.variant.freezesRoundClock
        }
        let hit = GameEvent.hit(id: mole.id, kind: mole.kind, position: mole.position, points: score.points - pointsBefore)
        guard isPerfect else { return [hit] + comboEvents }
        score = score.adding(bonus: GameConstants.perfectBonus)
        return [hit, .perfect(id: mole.id, position: mole.position, bonus: GameConstants.perfectBonus)] + comboEvents
    }

    /// Whether a mole has been up for no longer than the Perfect window.
    func isWithinPerfectWindow(_ mole: MoleModel) -> Bool {
        guard configuration.perfectWindow > 0, let remaining = remainingLifetimes[mole.id] else { return false }
        return mole.visibleDuration - remaining <= configuration.perfectWindow + 1e-9
    }

    /// A bomb can't be detonated while it's still rising out of its hole, so a
    /// tap already on its way to a hole the bomb just appeared in is forgiven.
    func isBombArmed(_ bomb: BombModel) -> Bool {
        guard let remaining = remainingLifetimes[bomb.id] else { return false }
        return bomb.visibleDuration - remaining >= GameConstants.bombRiseDuration - 1e-9
    }

    private mutating func penaliseEscape() -> [GameEvent] {
        guard let perHeart = configuration.escapesPerHeart, perHeart > 0, hearts > 0 else { return [] }
        penalisedEscapes += 1
        guard penalisedEscapes % perHeart == 0 else { return [] }
        hearts -= 1
        stats.heartsLost += 1
        return [.heartLost(remaining: hearts)]
    }

    private mutating func detonateBomb(at index: Int) -> [GameEvent] {
        let bomb = bombs[index]
        guard !bomb.isExploded, isBombArmed(bomb) else { return [] }

        bombs[index].isExploded = true
        remainingLifetimes[bomb.id] = GameConstants.bombExplodedDisplayDuration
        hearts = max(0, hearts - 1)
        stats.heartsLost += 1
        var events: [GameEvent] = [.bombHit(id: bomb.id, position: bomb.position), .heartLost(remaining: hearts)]
        events += registerScore(hit: false)
        return events
    }

    /// Taps that landed on nothing new (an already-hit mole, a bomb still
    /// rising) don't count either way.
    private mutating func recordTap(_ events: [GameEvent]) {
        for event in events {
            switch event {
            case .hit(_, let kind, _, _):
                stats.successfulTaps += 1
                stats.totalTaps += 1
                stats.molesHit += 1
                if kind == .goldenMole { stats.goldenHits += 1 }
            case .cracked, .bossHit:
                stats.successfulTaps += 1
                stats.totalTaps += 1
            case .emptyTap, .bombHit:
                stats.totalTaps += 1
            case .perfect:
                stats.perfects += 1
            case .spawned, .escaped, .heartLost, .comboChanged, .levelUp, .roundEnded, .feverStarted, .feverEnded,
                 .bossAppeared, .bossHopped, .bossDefeated, .bossEscaped:
                break
            }
        }
    }

    private mutating func endRound(_ reason: RoundEndReason) -> [GameEvent] {
        state = .gameOver
        endReason = reason
        let bonus = stats.accuracyPercent * configuration.accuracyBonusPerPercent
        stats.accuracyBonus = bonus
        score = score.adding(bonus: bonus)
        return [.roundEnded(finalScore: score.points)]
    }

    var roundSummary: RoundSummary {
        RoundSummary(
            finalScore: score.points,
            previousBest: highScoreAtStart,
            stats: stats,
            endReason: endReason ?? .timeUp
        )
    }

    private mutating func registerScore(hit: Bool, basePoints: Int = GameConstants.basePointsPerHit) -> [GameEvent] {
        let previousCombo = score.combo
        let feverMultiplier = isFeverActive ? GameConstants.feverPointsMultiplier : 1
        score = score.adding(hit: hit, basePoints: basePoints * feverMultiplier)
        stats.bestCombo = max(stats.bestCombo, score.combo)
        guard score.combo != previousCombo else { return [] }
        var events: [GameEvent] = [.comboChanged(from: previousCombo, to: score.combo)]
        if score.combo == 0, isFeverActive {
            feverRemaining = 0
            events.append(.feverEnded)
        } else if score.combo > 0, score.combo.isMultiple(of: GameConstants.feverComboStep) {
            feverRemaining = GameConstants.feverDuration
            stats.fevers += 1
            events.append(.feverStarted(duration: GameConstants.feverDuration))
        }
        return events
    }
}

extension MoleModel {
    var kind: OccupantKind { variant.kind }
}

extension UUID {
    init(using generator: inout some RandomNumberGenerator) {
        let high = generator.next()
        let low = generator.next()
        let bytes = withUnsafeBytes(of: (high.bigEndian, low.bigEndian)) { Array($0) }
        self.init(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
            bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
        ))
    }
}

/// How long game time freezes after a tap's events.
nonisolated enum HitStop {
    static func duration(for events: [GameEvent]) -> TimeInterval {
        events.map(duration(for:)).max() ?? 0
    }

    static func duration(for event: GameEvent) -> TimeInterval {
        switch event {
        case .hit, .cracked, .bossHit:
            GameConstants.hitStopOnHit
        case .bombHit, .bossDefeated:
            GameConstants.hitStopOnBomb
        case .spawned, .escaped, .emptyTap, .comboChanged, .levelUp, .roundEnded, .heartLost, .feverStarted, .feverEnded, .perfect,
             .bossAppeared, .bossHopped, .bossEscaped:
            0
        }
    }
}
