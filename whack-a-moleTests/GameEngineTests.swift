import XCTest
@testable import whack_a_mole

@MainActor
final class GameEngineTests: XCTestCase {

    private let topLeft = GridPosition(column: 0, row: 0)
    private let centre = GridPosition(column: 1, row: 1)

    private func makeEngine(
        seed: UInt64 = 1,
        bombProbability: Double = 0.15,
        hatMoleProbability: Double = 0.2,
        highScore: Int = 0,
        perfectWindow: TimeInterval = 0,
        roundDuration: TimeInterval? = nil
    ) -> GameEngine {
        var configuration = GameEngine.Configuration()
        configuration.bombProbability = bombProbability
        configuration.hatMoleProbability = hatMoleProbability
        configuration.perfectWindow = perfectWindow
        configuration.roundDuration = roundDuration
        var engine = GameEngine(configuration: configuration, generator: SeededGenerator(seed: seed), highScore: highScore)
        engine.start()
        return engine
    }

    // MARK: - Lifecycle

    func test_init_isIdle() {
        let engine = GameEngine(generator: SeededGenerator(seed: 1))

        XCTAssertEqual(engine.state, .idle)
    }

    func test_start_transitionsToPlaying() {
        XCTAssertEqual(makeEngine().state, .playing)
    }

    func test_start_doesNothing_whenAlreadyPlaying() {
        var engine = makeEngine()
        engine.spawnMole(at: topLeft)

        engine.start()

        XCTAssertEqual(engine.moles.count, 1)
    }

    func test_start_afterGameOver_resetsBoardScoreAndDifficulty_butKeepsHighScore() {
        var engine = makeEngine()
        engine.spawnMole(at: topLeft)
        _ = engine.tap(at: topLeft)
        _ = engine.advance(by: GameConstants.levelUpInterval)
        loseHearts(GameConstants.startingHearts, engine: &engine)
        XCTAssertEqual(engine.state, .gameOver)
        let highScore = engine.score.highScore

        engine.start()

        XCTAssertEqual(engine.state, .playing)
        XCTAssertTrue(engine.moles.isEmpty)
        XCTAssertTrue(engine.bombs.isEmpty)
        XCTAssertEqual(engine.elapsedTime, 0)
        XCTAssertEqual(engine.level, 1)
        XCTAssertEqual(engine.score.points, 0)
        XCTAssertEqual(engine.score.combo, 0)
        XCTAssertEqual(engine.score.highScore, highScore)
    }

    func test_init_carriesInjectedHighScore() {
        XCTAssertEqual(makeEngine(highScore: 900).score.highScore, 900)
    }

    func test_stop_resetsToIdle_andClearsBoard() {
        var engine = makeEngine()
        engine.spawnMole(at: topLeft)
        engine.spawnBomb(at: centre)

        engine.stop()

        XCTAssertEqual(engine.state, .idle)
        XCTAssertTrue(engine.moles.isEmpty)
        XCTAssertTrue(engine.bombs.isEmpty)
    }

    // MARK: - Time

    func test_advance_incrementsElapsedTime() {
        var engine = makeEngine()

        _ = engine.advance(by: 0.25)
        _ = engine.advance(by: 0.25)

        XCTAssertEqual(engine.elapsedTime, 0.5, accuracy: 0.0001)
    }

    func test_advance_doesNothing_whenNotPlaying() {
        var engine = GameEngine(generator: SeededGenerator(seed: 1))

        let events = engine.advance(by: 5)

        XCTAssertTrue(events.isEmpty)
        XCTAssertEqual(engine.elapsedTime, 0)
    }

    func test_advance_reachingLevelUpInterval_incrementsLevel_andEmitsEvent() {
        var engine = makeEngine()

        let events = engine.advance(by: GameConstants.levelUpInterval)

        XCTAssertEqual(engine.level, 2)
        XCTAssertTrue(events.contains(.levelUp(level: 2)))
    }

    func test_advance_beforeLevelUpInterval_keepsLevel() {
        var engine = makeEngine()

        _ = engine.advance(by: GameConstants.levelUpInterval - 0.1)

        XCTAssertEqual(engine.level, 1)
    }

    func test_levelUp_shortensSpawnIntervalAndVisibleDuration() {
        var engine = makeEngine()
        let before = engine.difficulty

        _ = engine.advance(by: GameConstants.levelUpInterval)

        XCTAssertLessThan(engine.difficulty.spawnInterval, before.spawnInterval)
        XCTAssertLessThan(engine.difficulty.visibleDuration, before.visibleDuration)
    }

    func test_effectiveBombProbability_increasesWithLevel() {
        var engine = makeEngine(bombProbability: 0.15)

        _ = engine.advance(by: GameConstants.levelUpInterval)

        XCTAssertEqual(
            engine.effectiveBombProbability,
            0.15 + GameConstants.bombProbabilityIncreasePerLevel,
            accuracy: 0.0001
        )
    }

    func test_effectiveBombProbability_isClampedToMaximum() {
        var engine = makeEngine(bombProbability: 0.49)

        for _ in 0..<50 {
            engine.stop()
            engine.start()
            _ = engine.advance(by: GameConstants.levelUpInterval * 10)
        }

        XCTAssertEqual(engine.effectiveBombProbability, GameConstants.maxBombProbability, accuracy: 0.0001)
    }

    // MARK: - Spawning

    func test_advance_spawnsFirstOccupant_afterSpawnInterval() {
        var engine = makeEngine()

        let before = engine.advance(by: GameConstants.defaultSpawnInterval - 0.01)
        let after = engine.advance(by: 0.02)

        XCTAssertTrue(before.isEmpty)
        XCTAssertEqual(after.filter { if case .spawned = $0 { true } else { false } }.count, 1)
        XCTAssertEqual(engine.moles.count + engine.bombs.count, 1)
    }

    func test_spawn_withZeroBombProbability_onlySpawnsMoles() {
        var engine = makeEngine(bombProbability: 0, hatMoleProbability: 0)

        _ = engine.advance(by: 1.1)

        XCTAssertTrue(engine.bombs.isEmpty)
        XCTAssertFalse(engine.moles.isEmpty)
        XCTAssertTrue(engine.moles.allSatisfy { !$0.wearsHat })
    }

    func test_spawn_neverUsesAnOccupiedHole() {
        var engine = makeEngine(seed: 7, bombProbability: 0)

        for _ in 0..<40 {
            _ = engine.advance(by: 0.1)
            let positions = engine.moles.map(\.position) + engine.bombs.map(\.position)
            XCTAssertEqual(Set(positions).count, positions.count)
        }
    }

    func test_spawnMole_usesCurrentDifficultyVisibleDuration() {
        var engine = makeEngine()
        _ = engine.advance(by: GameConstants.levelUpInterval)
        let clearPosition = engine.freePositions[0]

        engine.spawnMole(at: clearPosition)

        XCTAssertEqual(engine.moles.last?.visibleDuration, engine.difficulty.visibleDuration)
    }

    func test_spawnMole_isIgnored_onOccupiedHole() {
        var engine = makeEngine()
        engine.spawnBomb(at: topLeft)

        let events = engine.spawnMole(at: topLeft)

        XCTAssertTrue(events.isEmpty)
        XCTAssertTrue(engine.moles.isEmpty)
    }

    func test_sameSeed_producesIdenticalRounds() {
        var first = makeEngine(seed: 123)
        var second = makeEngine(seed: 123)

        let firstEvents = (0..<60).flatMap { _ in first.advance(by: 0.1) }
        let secondEvents = (0..<60).flatMap { _ in second.advance(by: 0.1) }

        XCTAssertFalse(firstEvents.isEmpty)
        XCTAssertEqual(firstEvents, secondEvents)
    }

    func test_advance_withOneLongStep_matchesManySmallSteps() {
        var oneStep = makeEngine(seed: 77)
        var manySteps = makeEngine(seed: 77)

        let oneStepEvents = oneStep.advance(by: 20)
        let manyStepEvents = (0..<400).flatMap { _ in manySteps.advance(by: GameEngine.maxStep) }

        XCTAssertFalse(oneStepEvents.isEmpty)
        XCTAssertEqual(oneStepEvents, Array(manyStepEvents.prefix(oneStepEvents.count)))
        XCTAssertLessThanOrEqual(abs(manyStepEvents.count - oneStepEvents.count), 1, "Only a float-boundary event may differ")
        XCTAssertLessThan(oneStep.moles.count + oneStep.bombs.count, 9)
    }

    // MARK: - Escapes

    func test_moleEscape_removesMole_breaksCombo_andEmitsEvents() {
        var engine = makeEngine()
        engine.spawnMole(at: centre)
        _ = engine.tap(at: centre)
        engine.spawnMole(at: topLeft)
        let escapee = engine.moles.first { $0.position == topLeft }!

        let events = engine.advance(by: escapee.visibleDuration + GameConstants.hitStopOnHit)

        XCTAssertFalse(engine.moles.contains { $0.id == escapee.id })
        XCTAssertEqual(engine.score.combo, 0)
        XCTAssertTrue(events.contains(.escaped(id: escapee.id, kind: .mole, position: topLeft)))
        XCTAssertTrue(events.contains(.comboChanged(from: 1, to: 0)))
    }

    func test_bombExpiry_removesBomb_withoutAffectingCombo() {
        var engine = makeEngine()
        engine.spawnMole(at: centre)
        _ = engine.tap(at: centre)
        engine.spawnBomb(at: topLeft)

        let events = engine.advance(by: GameConstants.defaultBombVisibleDuration + GameConstants.hitStopOnHit + 0.001)

        XCTAssertTrue(engine.bombs.isEmpty)
        XCTAssertEqual(engine.score.combo, 1)
        XCTAssertTrue(events.contains { if case .escaped(_, .bomb, _) = $0 { true } else { false } })
    }

    // MARK: - Tapping

    func test_tap_onMole_marksHit_scores_andEmitsHit() {
        var engine = makeEngine()
        engine.spawnMole(at: topLeft)
        let mole = engine.moles[0]

        let events = engine.tap(at: topLeft)

        XCTAssertTrue(engine.moles[0].isHit)
        XCTAssertEqual(engine.score.points, GameConstants.basePointsPerHit)
        XCTAssertEqual(events.first, .hit(id: mole.id, kind: .mole, position: topLeft, points: GameConstants.basePointsPerHit))
        XCTAssertTrue(events.contains(.comboChanged(from: 0, to: 1)))
    }

    func test_tap_onHitMole_doesNothing() {
        var engine = makeEngine()
        engine.spawnMole(at: topLeft)
        _ = engine.tap(at: topLeft)

        let events = engine.tap(at: topLeft)

        XCTAssertTrue(events.isEmpty)
        XCTAssertEqual(engine.score.combo, 1)
    }

    func test_hitMole_isRemoved_afterHitDisplayDuration_withoutBreakingCombo() {
        var engine = makeEngine()
        engine.spawnMole(at: topLeft)
        _ = engine.tap(at: topLeft)

        let events = engine.advance(by: GameConstants.moleHitDisplayDuration + GameConstants.hitStopOnHit)

        XCTAssertFalse(engine.moles.contains { $0.position == topLeft })
        XCTAssertEqual(engine.score.combo, 1)
        XCTAssertFalse(events.contains { $0.isComboBreak })
    }

    func test_consecutiveHits_growCombo_atTheFirstTier() {
        var engine = makeEngine()
        engine.spawnMole(at: topLeft)
        engine.spawnMole(at: centre)

        _ = engine.tap(at: topLeft)
        let second = engine.tap(at: centre)

        XCTAssertEqual(engine.score.combo, 2)
        XCTAssertEqual(engine.score.points, GameConstants.basePointsPerHit * 2)
        XCTAssertTrue(second.contains { if case .hit(_, _, _, let points) = $0 { points == GameConstants.basePointsPerHit } else { false } })
    }

    func test_fifthHitInARow_reportsDoublePoints() {
        var engine = makeEngine()
        let spots = Array(engine.allPositions.prefix(5))
        spots.forEach { engine.spawnMole(at: $0) }
        spots.dropLast().forEach { _ = engine.tap(at: $0) }

        let fifth = engine.tap(at: spots[4])

        XCTAssertTrue(fifth.contains { if case .hit(_, _, _, let points) = $0 { points == GameConstants.basePointsPerHit * 2 } else { false } })
    }

    func test_tap_onEmptyHole_breaksCombo_andEmitsEmptyTap() {
        var engine = makeEngine()
        engine.spawnMole(at: topLeft)
        _ = engine.tap(at: topLeft)

        let events = engine.tap(at: centre)

        XCTAssertEqual(engine.score.combo, 0)
        XCTAssertEqual(events, [.emptyTap(position: centre), .comboChanged(from: 1, to: 0)])
    }

    func test_tap_onEmptyHole_withNoCombo_emitsOnlyEmptyTap() {
        var engine = makeEngine()

        XCTAssertEqual(engine.tap(at: centre), [.emptyTap(position: centre)])
    }

    func test_tap_doesNothing_whenNotPlaying() {
        var engine = GameEngine(generator: SeededGenerator(seed: 1))

        XCTAssertTrue(engine.tap(at: centre).isEmpty)
    }

    // MARK: - Hat moles

    func test_hatMole_firstHit_cracksWithoutScoring() {
        var engine = makeEngine()
        engine.spawnMole(at: topLeft, wearsHat: true)
        let mole = engine.moles[0]

        let events = engine.tap(at: topLeft)

        XCTAssertEqual(events, [.cracked(id: mole.id, position: topLeft)])
        XCTAssertTrue(engine.moles[0].isCracked)
        XCTAssertFalse(engine.moles[0].isHit)
        XCTAssertEqual(engine.score.points, 0)
    }

    func test_hatMole_secondHit_defeats_andAwardsHelmetPoints() {
        var engine = makeEngine()
        engine.spawnMole(at: topLeft, wearsHat: true)
        _ = engine.tap(at: topLeft)

        let events = engine.tap(at: topLeft)

        XCTAssertTrue(engine.moles[0].isHit)
        XCTAssertEqual(engine.score.points, GameConstants.helmetMolePoints)
        XCTAssertTrue(events.contains { if case .hit(_, .hatMole, _, _) = $0 { true } else { false } })
    }

    func test_hatMole_crackedButNotDefeated_stillEscapes_onOriginalTimer() {
        var engine = makeEngine()
        engine.spawnMole(at: topLeft, wearsHat: true)
        let visibleDuration = engine.moles[0].visibleDuration
        _ = engine.advance(by: visibleDuration / 2)
        _ = engine.tap(at: topLeft)

        let events = engine.advance(by: visibleDuration / 2 + GameConstants.hitStopOnHit)

        XCTAssertTrue(engine.moles.isEmpty)
        XCTAssertTrue(events.contains { if case .escaped(_, .hatMole, _) = $0 { true } else { false } })
    }

    // MARK: - Bombs

    func test_tap_onBomb_explodes_costsAHeart_breaksCombo_andKeepsPlaying() {
        var engine = makeEngine()
        engine.spawnMole(at: centre)
        _ = engine.tap(at: centre)
        engine.spawnBomb(at: topLeft)
        let bomb = engine.bombs[0]
        _ = engine.advance(by: GameConstants.bombRiseDuration + GameConstants.hitStopOnHit)

        let events = engine.tap(at: topLeft)

        XCTAssertTrue(engine.bombs[0].isExploded)
        XCTAssertEqual(engine.hearts, GameConstants.startingHearts - 1)
        XCTAssertEqual(engine.state, .playing)
        XCTAssertEqual(engine.score.combo, 0)
        XCTAssertEqual(events, [
            .bombHit(id: bomb.id, position: topLeft),
            .heartLost(remaining: GameConstants.startingHearts - 1),
            .comboChanged(from: 1, to: 0),
        ])
    }

    func test_losingTheLastHeart_endsTheRound() {
        var engine = makeEngine()
        engine.spawnMole(at: centre)
        _ = engine.tap(at: centre)
        loseHearts(GameConstants.startingHearts - 1, engine: &engine)
        engine.spawnBomb(at: topLeft)
        _ = engine.advance(by: GameConstants.bombRiseDuration + GameConstants.hitStopOnBomb)

        let events = engine.tap(at: topLeft)

        XCTAssertEqual(engine.hearts, 0)
        XCTAssertEqual(engine.state, .gameOver)
        XCTAssertEqual(events.last, .roundEnded(finalScore: GameConstants.basePointsPerHit))
    }

    func test_round_startsWithFullHearts() {
        var engine = makeEngine()
        loseHearts(1, engine: &engine)
        engine.stop()

        engine.start()

        XCTAssertEqual(engine.hearts, GameConstants.startingHearts)
    }

    func test_explodedBomb_clearsAfterItsDisplayTime_withoutCountingAsAnEscape() {
        var engine = makeEngine()
        loseHearts(1, engine: &engine)

        let events = engine.advance(by: GameConstants.hitStopOnBomb + GameConstants.bombExplodedDisplayDuration + 0.01)

        XCTAssertTrue(engine.bombs.isEmpty)
        XCTAssertFalse(events.contains { if case .escaped = $0 { true } else { false } })
    }

    func test_explodedBomb_cannotBeHitAgain() {
        var engine = makeEngine()
        engine.spawnBomb(at: topLeft)
        _ = engine.advance(by: GameConstants.bombRiseDuration)
        _ = engine.tap(at: topLeft)

        let events = engine.tap(at: topLeft)

        XCTAssertTrue(events.isEmpty)
        XCTAssertEqual(engine.hearts, GameConstants.startingHearts - 1)
    }

    func test_afterGameOver_timeAndTapsAreIgnored() {
        var engine = makeEngine()
        loseHearts(GameConstants.startingHearts, engine: &engine)
        let elapsedAtGameOver = engine.elapsedTime

        XCTAssertTrue(engine.advance(by: 5).isEmpty)
        XCTAssertTrue(engine.tap(at: centre).isEmpty)
        XCTAssertEqual(engine.elapsedTime, elapsedAtGameOver)
    }

    // MARK: - Bomb telegraph

    func test_tapOnRisingBomb_isIgnored_andKeepsCombo() {
        var engine = makeEngine()
        engine.spawnMole(at: centre)
        _ = engine.tap(at: centre)
        engine.spawnBomb(at: topLeft)
        _ = engine.advance(by: GameConstants.bombRiseDuration / 2)

        let events = engine.tap(at: topLeft)

        XCTAssertTrue(events.isEmpty)
        XCTAssertEqual(engine.state, .playing)
        XCTAssertFalse(engine.bombs[0].isExploded)
        XCTAssertEqual(engine.score.combo, 1)
    }

    func test_bombArms_onceFullyRisen() {
        var engine = makeEngine()
        engine.spawnBomb(at: topLeft)
        XCTAssertFalse(engine.isBombArmed(engine.bombs[0]))

        _ = engine.advance(by: GameConstants.bombRiseDuration)

        XCTAssertTrue(engine.isBombArmed(engine.bombs[0]))
    }

    func test_tapOnArmedBomb_detonates() {
        var engine = makeEngine()
        engine.spawnBomb(at: topLeft)
        _ = engine.advance(by: GameConstants.bombRiseDuration)

        _ = engine.tap(at: topLeft)

        XCTAssertTrue(engine.bombs[0].isExploded)
    }

    /// Detonates `count` bombs in turn, each in its own hole.
    private func loseHearts(_ count: Int, engine: inout GameEngine) {
        for _ in 0..<count {
            guard let spot = engine.freePositions.last else { return XCTFail("No free hole for a bomb") }
            engine.spawnBomb(at: spot)
            _ = engine.advance(by: GameConstants.bombRiseDuration + GameConstants.hitStopOnBomb)
            _ = engine.tap(at: spot)
        }
    }

    // MARK: - UUID

    func test_seededUUID_isReproducible() {
        var first = SeededGenerator(seed: 5)
        var second = SeededGenerator(seed: 5)

        XCTAssertEqual(UUID(using: &first), UUID(using: &second))
        XCTAssertNotEqual(UUID(using: &first), UUID(using: &first))
    }

    // MARK: - Round timer

    func test_timedRound_startsWithTheFullDuration() {
        let engine = makeEngine(roundDuration: 60)

        XCTAssertEqual(engine.roundTimeRemaining, 60)
    }

    func test_roundClock_countsDown_withGameTime() {
        var engine = makeEngine(roundDuration: 60)

        _ = engine.advance(by: 12.5)

        XCTAssertEqual(engine.roundTimeRemaining ?? -1, 47.5, accuracy: 1e-9)
    }

    func test_roundEnds_whenTheClockRunsOut() {
        var engine = makeEngine(roundDuration: 2)
        engine.spawnMole(at: topLeft)
        _ = engine.tap(at: topLeft)

        let events = engine.advance(by: 3)

        XCTAssertEqual(engine.state, .gameOver)
        XCTAssertEqual(engine.roundTimeRemaining, 0)
        XCTAssertEqual(events.last, .roundEnded(finalScore: GameConstants.basePointsPerHit))
        XCTAssertEqual(events.filter { if case .roundEnded = $0 { true } else { false } }.count, 1)
    }

    func test_roundDoesNotEnd_beforeTheClockRunsOut() {
        var engine = makeEngine(roundDuration: 2)

        _ = engine.advance(by: 1.95)

        XCTAssertEqual(engine.state, .playing)
    }

    func test_nothingSpawns_afterTheRoundEnds() {
        var engine = makeEngine(roundDuration: 1)

        let events = engine.advance(by: GameConstants.defaultSpawnInterval + 5)

        XCTAssertFalse(events.contains { if case .spawned = $0 { true } else { false } })
    }

    func test_untimedRound_neverRunsOut() {
        var engine = makeEngine(roundDuration: nil)

        _ = engine.advance(by: 600)

        XCTAssertNil(engine.roundTimeRemaining)
        XCTAssertEqual(engine.state, .playing)
    }

    func test_hitStop_alsoPausesTheRoundClock() {
        var engine = makeEngine(roundDuration: 60)
        engine.spawnMole(at: topLeft)
        _ = engine.tap(at: topLeft)

        _ = engine.advance(by: GameConstants.hitStopOnHit)

        XCTAssertEqual(engine.roundTimeRemaining ?? -1, 60, accuracy: 1e-9)
    }

    func test_restart_refillsTheClock() {
        var engine = makeEngine(roundDuration: 60)
        _ = engine.advance(by: 20)
        engine.stop()

        engine.start()

        XCTAssertEqual(engine.roundTimeRemaining, 60)
    }

    func test_standardRound_isSixtySeconds() {
        XCTAssertEqual(GameEngine.Configuration.standard.roundDuration, 60)
    }

    // MARK: - Perfect

    func test_hitWithinThePerfectWindow_awardsTheBonus_andEmitsPerfect() {
        var engine = makeEngine(perfectWindow: GameConstants.perfectWindow)
        engine.spawnMole(at: topLeft)
        let mole = engine.moles[0]
        _ = engine.advance(by: GameConstants.perfectWindow - 0.05)

        let events = engine.tap(at: topLeft)

        XCTAssertEqual(engine.score.points, GameConstants.basePointsPerHit + GameConstants.perfectBonus)
        XCTAssertEqual(events.first, .hit(id: mole.id, kind: .mole, position: topLeft, points: GameConstants.basePointsPerHit))
        XCTAssertTrue(events.contains(.perfect(id: mole.id, position: topLeft, bonus: GameConstants.perfectBonus)))
    }

    func test_hitExactlyAtTheEndOfTheWindow_isStillPerfect() {
        var engine = makeEngine(perfectWindow: GameConstants.perfectWindow)
        engine.spawnMole(at: topLeft)
        _ = engine.advance(by: GameConstants.perfectWindow)

        let events = engine.tap(at: topLeft)

        XCTAssertTrue(events.contains { if case .perfect = $0 { true } else { false } })
    }

    func test_hitAfterTheWindow_isNotPerfect() {
        var engine = makeEngine(perfectWindow: GameConstants.perfectWindow)
        engine.spawnMole(at: topLeft)
        _ = engine.advance(by: GameConstants.perfectWindow + 0.05)

        let events = engine.tap(at: topLeft)

        XCTAssertEqual(engine.score.points, GameConstants.basePointsPerHit)
        XCTAssertFalse(events.contains { if case .perfect = $0 { true } else { false } })
    }

    func test_perfectBonus_isFlat_notMultiplied() {
        var engine = makeEngine(perfectWindow: GameConstants.perfectWindow)
        let spots = Array(engine.allPositions.prefix(5))
        spots.dropLast().forEach {
            engine.spawnMole(at: $0)
            _ = engine.tap(at: $0)
        }
        let before = engine.score.points
        engine.spawnMole(at: spots[4])

        _ = engine.tap(at: spots[4])

        XCTAssertEqual(engine.score.points - before, GameConstants.basePointsPerHit * 2 + GameConstants.perfectBonus)
    }

    func test_helmetMole_crackDoesNotScoreAPerfect_butAQuickDefeatDoes() {
        var engine = makeEngine(perfectWindow: GameConstants.perfectWindow)
        engine.spawnMole(at: topLeft, wearsHat: true)

        let crack = engine.tap(at: topLeft)
        let defeat = engine.tap(at: topLeft)

        XCTAssertFalse(crack.contains { if case .perfect = $0 { true } else { false } })
        XCTAssertTrue(defeat.contains { if case .perfect = $0 { true } else { false } })
    }

    func test_perfectsOff_whenTheWindowIsZero() {
        var engine = makeEngine(perfectWindow: 0)
        engine.spawnMole(at: topLeft)

        let events = engine.tap(at: topLeft)

        XCTAssertFalse(events.contains { if case .perfect = $0 { true } else { false } })
    }

    func test_standardConfiguration_usesTheDesignBibleWindow() {
        XCTAssertEqual(GameEngine.Configuration.standard.perfectWindow, 0.25)
        XCTAssertEqual(GameConstants.perfectBonus, 50)
    }

    // MARK: - Hit-stop

    func test_hit_freezesGameTime_forTheHitStop() {
        var engine = makeEngine()
        engine.spawnMole(at: topLeft)
        _ = engine.tap(at: topLeft)
        let before = engine.elapsedTime

        _ = engine.advance(by: GameConstants.hitStopOnHit)

        XCTAssertEqual(engine.elapsedTime, before, accuracy: 1e-9)
        XCTAssertEqual(engine.hitStopRemaining, 0, accuracy: 1e-9)
    }

    func test_hitStop_onlySwallowsItsOwnLength() {
        var engine = makeEngine()
        engine.spawnMole(at: topLeft)
        _ = engine.tap(at: topLeft)
        let before = engine.elapsedTime

        _ = engine.advance(by: 0.2)

        XCTAssertEqual(engine.elapsedTime - before, 0.2 - GameConstants.hitStopOnHit, accuracy: 1e-9)
    }

    func test_hitStop_isSpentAcrossSeveralShortFrames() {
        var engine = makeEngine()
        engine.spawnMole(at: topLeft)
        _ = engine.tap(at: topLeft)
        let before = engine.elapsedTime

        _ = engine.advance(by: 0.016)
        _ = engine.advance(by: 0.016)

        XCTAssertEqual(engine.elapsedTime, before, accuracy: 1e-9)
        XCTAssertEqual(engine.hitStopRemaining, GameConstants.hitStopOnHit - 0.032, accuracy: 1e-9)
    }

    func test_crackingAHelmet_alsoHitStops() {
        var engine = makeEngine()
        engine.spawnMole(at: topLeft, wearsHat: true)

        _ = engine.tap(at: topLeft)

        XCTAssertEqual(engine.hitStopRemaining, GameConstants.hitStopOnHit, accuracy: 1e-9)
    }

    func test_miss_doesNotHitStop() {
        var engine = makeEngine()

        _ = engine.tap(at: topLeft)

        XCTAssertEqual(engine.hitStopRemaining, 0)
    }

    func test_bomb_hitStopsLonger() {
        XCTAssertEqual(HitStop.duration(for: [.bombHit(id: UUID(), position: topLeft)]), GameConstants.hitStopOnBomb)
        XCTAssertGreaterThan(GameConstants.hitStopOnBomb, GameConstants.hitStopOnHit)
    }

    func test_hitStop_takesTheLongest_ofOneTapsEvents() {
        let events: [GameEvent] = [
            .hit(id: UUID(), kind: .mole, position: topLeft, points: 100),
            .bombHit(id: UUID(), position: topLeft),
            .comboChanged(from: 0, to: 1),
        ]

        XCTAssertEqual(HitStop.duration(for: events), GameConstants.hitStopOnBomb)
        XCTAssertEqual(HitStop.duration(for: [.emptyTap(position: topLeft)]), 0)
    }

    func test_newHit_duringAHitStop_doesNotShortenIt() {
        var engine = makeEngine()
        engine.spawnMole(at: topLeft)
        engine.spawnMole(at: centre)
        _ = engine.tap(at: topLeft)
        _ = engine.advance(by: 0.03)

        _ = engine.tap(at: centre)

        XCTAssertEqual(engine.hitStopRemaining, GameConstants.hitStopOnHit, accuracy: 1e-9)
    }

    func test_start_clearsAnyHitStop() {
        var engine = makeEngine()
        engine.spawnMole(at: topLeft)
        _ = engine.tap(at: topLeft)
        engine.stop()

        engine.start()

        XCTAssertEqual(engine.hitStopRemaining, 0)
    }
}
