import XCTest
@testable import whack_a_mole

final class KingMoleEngineTests: XCTestCase {

    private func makeEngine(bossHits: Int? = 3, roundDuration: TimeInterval = 1) -> GameEngine {
        var configuration = GameEngine.Configuration(spawnInterval: 1_000, perfectWindow: 0, roundDuration: roundDuration, accuracyBonusPerPercent: 0)
        configuration.bossHits = bossHits
        configuration.bossDuration = 10
        configuration.bossHopInterval = 1
        var engine = GameEngine(configuration: configuration, generator: SeededGenerator(seed: 9))
        engine.start()
        return engine
    }

    private func reachBoss(_ engine: inout GameEngine) -> [GameEvent] {
        engine.advance(by: 1.01)
    }

    func test_whenTheClockRunsOut_theKingAppears_insteadOfTheRoundEnding() {
        var engine = makeEngine()

        let events = reachBoss(&engine)

        XCTAssertEqual(engine.state, .playing)
        let boss = try? XCTUnwrap(engine.boss)
        XCTAssertEqual(boss?.hitsRemaining, 3)
        XCTAssertTrue(events.contains(.bossAppeared(position: boss!.position, hits: 3)))
        XCTAssertFalse(events.contains { if case .roundEnded = $0 { true } else { false } })
    }

    func test_withoutABoss_theRoundEndsOnTime() {
        var engine = makeEngine(bossHits: nil)

        _ = reachBoss(&engine)

        XCTAssertEqual(engine.state, .gameOver)
        XCTAssertNil(engine.boss)
    }

    func test_theBoardIsCleared_forTheKing() {
        var engine = makeEngine()
        _ = engine.spawnMole(at: GridPosition(column: 0, row: 0))
        _ = engine.spawnBomb(at: GridPosition(column: 1, row: 0))

        let events = reachBoss(&engine)

        XCTAssertTrue(engine.moles.isEmpty)
        XCTAssertTrue(engine.bombs.isEmpty)
        XCTAssertEqual(events.filter { if case .escaped = $0 { true } else { false } }.count, 2)
        XCTAssertEqual(engine.hearts, 3, "nothing cleared away costs anything")
    }

    func test_nothingElseSpawns_duringTheFight() {
        var configuration = GameEngine.Configuration(spawnInterval: 0.1, roundDuration: 1)
        configuration.bossHits = 3
        var engine = GameEngine(configuration: configuration, generator: SeededGenerator(seed: 2))
        engine.start()
        _ = engine.advance(by: 1.01)

        let events = engine.advance(by: 0.9)

        XCTAssertFalse(events.contains { if case .spawned = $0 { true } else { false } })
    }

    func test_hittingTheKing_countsDown_andHeHops() throws {
        var engine = makeEngine()
        _ = reachBoss(&engine)
        let start = try XCTUnwrap(engine.boss?.position)

        let events = engine.tap(at: start)

        XCTAssertEqual(engine.boss?.hitsRemaining, 2)
        XCTAssertTrue(events.contains(.bossHit(position: start, remaining: 2)))
        XCTAssertNotEqual(engine.boss?.position, start)
        XCTAssertGreaterThan(engine.score.points, 0)
    }

    func test_missingTheKing_breaksTheCombo_butDoesntHurtHim() throws {
        var engine = makeEngine()
        _ = reachBoss(&engine)
        let king = try XCTUnwrap(engine.boss?.position)
        let elsewhere = try XCTUnwrap(engine.allPositions.first { $0 != king })

        let events = engine.tap(at: elsewhere)

        XCTAssertEqual(engine.boss?.hitsRemaining, 3)
        XCTAssertTrue(events.contains(.emptyTap(position: elsewhere)))
    }

    func test_heHopsOnHisOwn_ifYoureTooSlow() throws {
        var engine = makeEngine()
        _ = reachBoss(&engine)
        let start = try XCTUnwrap(engine.boss?.position)

        let events = engine.advance(by: 1.05)

        XCTAssertNotEqual(engine.boss?.position, start)
        XCTAssertTrue(events.contains { if case .bossHopped(let from, _) = $0 { from == start } else { false } })
    }

    func test_landingEveryHit_defeatsTheKing_forTheBonus() throws {
        var engine = makeEngine()
        _ = reachBoss(&engine)
        var events: [GameEvent] = []
        let before = engine.score.points

        for _ in 0..<3 {
            let position = try XCTUnwrap(engine.boss?.position)
            events = engine.tap(at: position)
        }

        XCTAssertNil(engine.boss)
        XCTAssertEqual(engine.state, .gameOver)
        XCTAssertEqual(engine.endReason, .bossDefeated)
        XCTAssertTrue(engine.stats.bossDefeated)
        XCTAssertTrue(events.contains { if case .bossDefeated(_, let bonus) = $0 { bonus == GameConstants.bossBonus } else { false } })
        XCTAssertGreaterThanOrEqual(engine.score.points - before, GameConstants.bossBonus)
    }

    func test_ifTimeRunsOut_theKingEscapes_withNoBonus() {
        var engine = makeEngine()
        _ = reachBoss(&engine)

        let events = engine.advance(by: 10.1)

        XCTAssertNil(engine.boss)
        XCTAssertEqual(engine.endReason, .bossEscaped)
        XCTAssertFalse(engine.stats.bossDefeated)
        XCTAssertTrue(events.contains { if case .bossEscaped = $0 { true } else { false } })
    }

    func test_bossHits_countTowardAccuracy() throws {
        var engine = makeEngine()
        _ = reachBoss(&engine)

        _ = engine.tap(at: try XCTUnwrap(engine.boss?.position))

        XCTAssertEqual(engine.stats.successfulTaps, 1)
        XCTAssertEqual(engine.stats.totalTaps, 1)
    }

    func test_restart_bringsTheBossBack() {
        var engine = makeEngine()
        _ = reachBoss(&engine)
        engine.stop()

        engine.start()
        _ = reachBoss(&engine)

        XCTAssertNotNil(engine.boss)
    }

    func test_health_isTheShareOfHitsLeft() {
        let king = KingMoleModel(position: GridPosition(column: 0, row: 0), hitsRemaining: 4, maxHits: 10, timeUntilHop: 1)

        XCTAssertEqual(king.health, 0.4, accuracy: 1e-9)
    }
}

final class KingMoleStageTests: XCTestCase {

    func test_onlyStagesFiveAndTen_haveTheKing() {
        for stage in StageCatalog.stages {
            let hits = stage.rules.configuration.bossHits
            if stage.number == 5 || stage.number == 10 {
                XCTAssertEqual(hits, 10, "stage \(stage.number)")
            } else {
                XCTAssertNil(hits, "stage \(stage.number)")
            }
        }
        XCTAssertNil(ModeRules.endless.configuration.bossHits)
    }

    func test_reactions_toTheKing() {
        let spot = GridPosition(column: 1, row: 1)

        XCTAssertEqual(AudioDirector.cues(for: .bossAppeared(position: spot, hits: 10)), [.kingRoar])
        XCTAssertEqual(AudioDirector.cues(for: .bossDefeated(position: spot, bonus: 2_000)), [.bombBlast, .victoryFanfare])
        XCTAssertEqual(HapticsDirector.feedback(for: .bossHit(position: spot, remaining: 3)), [.heavyImpact])
        XCTAssertEqual(BoardEffect.burst(for: .bossDefeated(position: spot, bonus: 2_000))?.0, .coins)
        XCTAssertEqual(ShakeTrauma.amount(for: .bossDefeated(position: spot, bonus: 2_000)), ShakeTrauma.bomb)
        XCTAssertFalse(SoundBank.notes(for: .kingRoar).isEmpty)
        XCTAssertFalse(SoundBank.notes(for: .victoryFanfare).isEmpty)
    }

    func test_comicPops_announceTheKing_andTheKnockout() {
        var director = ComicPopDirector()
        let spot = GridPosition(column: 0, row: 0)

        XCTAssertEqual(director.pop(for: .bossAppeared(position: spot, hits: 10))?.word, .king)
        XCTAssertEqual(director.pop(for: .bossDefeated(position: spot, bonus: 2_000))?.word, .knockout)
        XCTAssertEqual(director.pop(for: .bossDefeated(position: spot, bonus: 2_000))?.points, 2_000)
    }

    func test_autoplay_chasesTheKing() {
        var bot = AutoplayBot(skill: AutoplayBot.Skill(reactionRange: 0.2...0.2, missChance: 0), generator: SeededGenerator(seed: 1))
        let a = GridPosition(column: 0, row: 0)
        let b = GridPosition(column: 2, row: 1)

        bot.observe([.bossAppeared(position: a, hits: 10)], at: 0)
        bot.observe([.bossHopped(from: a, to: b)], at: 0.1)

        XCTAssertEqual(bot.plannedTaps.map(\.position), [b])
        bot.observe([.bossDefeated(position: b, bonus: 2_000)], at: 0.2)
        XCTAssertTrue(bot.plannedTaps.isEmpty)
    }

    @MainActor
    func test_resultsTitles_forTheKing() {
        func title(_ reason: RoundEndReason) -> String {
            ResultsViewModel(summary: RoundSummary(finalScore: 1, previousBest: 0, stats: RoundStats(), endReason: reason)).title
        }
        XCTAssertEqual(title(.bossDefeated), "KING DOWN!")
        XCTAssertEqual(title(.bossEscaped), "THE KING ESCAPED!")
    }

    @MainActor
    func test_stageMap_marksBossStages() {
        let viewModel = StageMapViewModel(progress: StageProgress(stars: [1: 1, 2: 1, 3: 1, 4: 1]))

        XCTAssertTrue(viewModel.isBossStage(5))
        XCTAssertFalse(viewModel.isBossStage(4))
        XCTAssertEqual(viewModel.accessibilityLabel(for: 5), "Stage 5, King Mole, 0 of 3 stars")
        XCTAssertEqual(viewModel.accessibilityLabel(for: 10), "Stage 10, King Mole, locked")
    }

    @MainActor
    func test_autoplayGame_canBeatTheKing() {
        var configuration = StageCatalog.stage(5)!.rules.configuration
        configuration.roundDuration = 2
        let viewModel = GameViewModel(
            scoreViewModel: ScoreViewModel(),
            audioManager: makeSilentAudioManager(),
            configuration: configuration,
            generator: SeededGenerator(seed: 4),
            loop: GameLoop(clock: ManualFrameClock()),
            autoplay: AutoplayBot(skill: AutoplayBot.Skill(reactionRange: 0.2...0.25, missChance: 0), generator: SeededGenerator(seed: 5))
        )
        viewModel.start()

        for _ in 0..<400 where viewModel.state == .playing {
            viewModel.advance(by: 0.05)
        }

        XCTAssertEqual(viewModel.results?.summary.endReason, .bossDefeated)
    }
}
