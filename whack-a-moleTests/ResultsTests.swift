import XCTest
@testable import whack_a_mole

final class RoundStatsEngineTests: XCTestCase {

    private let spot = GridPosition(column: 1, row: 1)
    private let empty = GridPosition(column: 0, row: 0)

    private func makeEngine(roundDuration: TimeInterval? = nil, highScore: Int = 0, perfectWindow: TimeInterval = 0) -> GameEngine {
        var configuration = GameEngine.Configuration()
        configuration.spawnInterval = 1_000
        configuration.spawnTable = .uniform(.shares())
        configuration.perfectWindow = perfectWindow
        configuration.roundDuration = roundDuration
        var engine = GameEngine(configuration: configuration, generator: SeededGenerator(seed: 11), highScore: highScore)
        engine.start()
        return engine
    }

    func test_hitsAndMisses_feedAccuracy() {
        var engine = makeEngine()
        for _ in 0..<3 {
            engine.spawnMole(at: spot)
            _ = engine.tap(at: spot)
            _ = engine.advance(by: 0.5)
        }
        _ = engine.tap(at: empty)

        XCTAssertEqual(engine.stats.successfulTaps, 3)
        XCTAssertEqual(engine.stats.totalTaps, 4)
        XCTAssertEqual(engine.stats.accuracyPercent, 75)
        XCTAssertEqual(engine.stats.molesHit, 3)
    }

    func test_helmetCrack_countsAsASuccessfulTap_butNotAMoleHit() {
        var engine = makeEngine()
        engine.spawnMole(at: spot, variant: .helmet)

        _ = engine.tap(at: spot)

        XCTAssertEqual(engine.stats.successfulTaps, 1)
        XCTAssertEqual(engine.stats.molesHit, 0)
    }

    func test_bombTap_isAMiss() {
        var engine = makeEngine()
        engine.spawnBomb(at: spot)
        _ = engine.advance(by: GameConstants.bombRiseDuration + 0.01)

        _ = engine.tap(at: spot)

        XCTAssertEqual(engine.stats.totalTaps, 1)
        XCTAssertEqual(engine.stats.successfulTaps, 0)
    }

    func test_tapOnAnAlreadyHitMole_doesNotCount() {
        var engine = makeEngine()
        engine.spawnMole(at: spot)
        _ = engine.tap(at: spot)

        _ = engine.tap(at: spot)

        XCTAssertEqual(engine.stats.totalTaps, 1)
    }

    func test_bestCombo_remembersThePeak_afterABreak() {
        var engine = makeEngine()
        for _ in 0..<4 {
            engine.spawnMole(at: spot)
            _ = engine.tap(at: spot)
            _ = engine.advance(by: 0.5)
        }
        _ = engine.tap(at: empty)

        XCTAssertEqual(engine.score.combo, 0)
        XCTAssertEqual(engine.stats.bestCombo, 4)
    }

    func test_perfectsAndGoldenHits_areCounted() {
        var engine = makeEngine(perfectWindow: 0.25)
        engine.spawnMole(at: spot, variant: .golden)

        _ = engine.tap(at: spot)

        XCTAssertEqual(engine.stats.perfects, 1)
        XCTAssertEqual(engine.stats.goldenHits, 1)
    }

    func test_roundEnd_addsTheAccuracyBonus_toTheFinalScore() {
        var engine = makeEngine(roundDuration: 2)
        engine.spawnMole(at: spot)
        _ = engine.tap(at: spot)
        _ = engine.tap(at: empty)

        let events = engine.advance(by: 3)

        let bonus = 50 * GameConstants.accuracyBonusPerPercent
        XCTAssertEqual(engine.stats.accuracyBonus, bonus)
        XCTAssertEqual(engine.score.points, GameConstants.basePointsPerHit + bonus)
        XCTAssertEqual(events.last, .roundEnded(finalScore: GameConstants.basePointsPerHit + bonus))
        XCTAssertEqual(engine.roundSummary.endReason, .timeUp)
    }

    func test_theFinalBombTap_countsTowardAccuracy() {
        var engine = makeEngine()
        let bombSpots = [GridPosition(column: 0, row: 0), GridPosition(column: 1, row: 0), GridPosition(column: 2, row: 0)]

        for position in bombSpots {
            engine.spawnBomb(at: position)
            _ = engine.advance(by: GameConstants.bombRiseDuration + GameConstants.hitStopOnBomb + 0.01)
            _ = engine.tap(at: position)
        }

        XCTAssertEqual(engine.state, .gameOver)
        XCTAssertEqual(engine.stats.totalTaps, 3)
        XCTAssertEqual(engine.roundSummary.endReason, .outOfHearts)
    }

    func test_noTaps_meansNoAccuracyBonus() {
        var engine = makeEngine(roundDuration: 1)

        _ = engine.advance(by: 2)

        XCTAssertEqual(engine.stats.accuracyPercent, 0)
        XCTAssertEqual(engine.score.points, 0)
    }

    func test_summary_comparesAgainstTheBestFromBeforeTheRound() {
        var engine = makeEngine(roundDuration: 1, highScore: 50)
        engine.spawnMole(at: spot)
        _ = engine.tap(at: spot)
        _ = engine.advance(by: 2)

        XCTAssertEqual(engine.roundSummary.previousBest, 50)
        XCTAssertTrue(engine.roundSummary.isNewBest)
    }

    func test_restart_clearsStats() {
        var engine = makeEngine()
        engine.spawnMole(at: spot)
        _ = engine.tap(at: spot)
        engine.stop()

        engine.start()

        XCTAssertEqual(engine.stats, RoundStats())
    }
}

final class RoundSummaryTests: XCTestCase {

    private func summary(score: Int, best: Int = 0, goldenHits: Int = 0) -> RoundSummary {
        var stats = RoundStats()
        stats.goldenHits = goldenHits
        return RoundSummary(finalScore: score, previousBest: best, stats: stats, endReason: .timeUp)
    }

    func test_coins_areAHundredthOfTheScore_plusFivePerGoldenMole() {
        XCTAssertEqual(summary(score: 12_345).coinsEarned, 123)
        XCTAssertEqual(summary(score: 12_345, goldenHits: 2).coinsEarned, 133)
        XCTAssertEqual(summary(score: 99).coinsEarned, 0)
    }

    func test_newBest_onlyWhenBeatingThePreviousBest() {
        XCTAssertTrue(summary(score: 101, best: 100).isNewBest)
        XCTAssertFalse(summary(score: 100, best: 100).isNewBest)
        XCTAssertFalse(summary(score: 0, best: 0).isNewBest)
    }

    func test_stars_atEachThreshold() {
        let thresholds = StarThresholds(one: 100, two: 200, three: 300)

        XCTAssertEqual(thresholds.stars(for: 99), 0)
        XCTAssertEqual(thresholds.stars(for: 100), 1)
        XCTAssertEqual(thresholds.stars(for: 250), 2)
        XCTAssertEqual(thresholds.stars(for: 300), 3)
        XCTAssertEqual(thresholds.stars(for: 9_999), 3)
    }

    func test_standardThresholds_climb() {
        let standard = StarThresholds.standard
        XCTAssertLessThan(standard.one, standard.two)
        XCTAssertLessThan(standard.two, standard.three)
    }
}

final class ResultsTimelineTests: XCTestCase {

    private let timeline = ResultsTimeline(finalScore: 10_000, stars: 2, isNewBest: true)

    func test_scoreCountsUp_fromZero_toTheFinalScore() {
        XCTAssertEqual(timeline.displayedScore(at: 0), 0)
        let midway = timeline.displayedScore(at: ResultsTimeline.countUpStart + ResultsTimeline.countUpDuration / 2)
        XCTAssertGreaterThan(midway, 5_000, "eases out, so past halfway at half time")
        XCTAssertLessThan(midway, 10_000)
        XCTAssertEqual(timeline.displayedScore(at: 10), 10_000)
    }

    func test_starsLand_oneAtATime_afterTheCountUp() {
        XCTAssertEqual(timeline.revealedStars(at: ResultsTimeline.countUpStart + ResultsTimeline.countUpDuration), 0)
        XCTAssertEqual(timeline.revealedStars(at: timeline.starRevealTime(0)), 1)
        XCTAssertEqual(timeline.revealedStars(at: timeline.starRevealTime(1) - 0.01), 1)
        XCTAssertEqual(timeline.revealedStars(at: timeline.starRevealTime(1)), 2)
        XCTAssertEqual(timeline.revealedStars(at: 99), 2)
    }

    func test_ribbon_comesAfterTheLastStar_andOnlyForANewBest() {
        XCTAssertFalse(timeline.showsRibbon(at: timeline.starRevealTime(1)))
        XCTAssertTrue(timeline.showsRibbon(at: timeline.ribbonTime))
        XCTAssertFalse(ResultsTimeline(finalScore: 10, stars: 0, isNewBest: false).showsRibbon(at: 99))
    }
}

@MainActor
final class ResultsViewModelTests: XCTestCase {

    private func makeViewModel(score: Int, reason: RoundEndReason = .timeUp, openedAt: Date = Date(timeIntervalSince1970: 1_000)) -> ResultsViewModel {
        var stats = RoundStats()
        stats.successfulTaps = 9
        stats.totalTaps = 10
        stats.bestCombo = 17
        stats.perfects = 4
        let summary = RoundSummary(finalScore: score, previousBest: 0, stats: stats, endReason: reason)
        return ResultsViewModel(summary: summary, thresholds: StarThresholds(one: 100, two: 200, three: 300), openedAt: openedAt)
    }

    func test_title_saysWhyTheRoundEnded() {
        XCTAssertEqual(makeViewModel(score: 0).title, "TIME'S UP!")
        XCTAssertEqual(makeViewModel(score: 0, reason: .outOfHearts).title, "OUT OF HEARTS!")
    }

    func test_statTexts() {
        let viewModel = makeViewModel(score: 250)

        XCTAssertEqual(viewModel.accuracyText, "90%")
        XCTAssertEqual(viewModel.bestComboText, "17")
        XCTAssertEqual(viewModel.perfectsText, "4")
        XCTAssertEqual(viewModel.coinsText, "+2")
        XCTAssertEqual(viewModel.stars, 2)
    }

    func test_nextStarTarget_isTheNextThreshold_untilAllThreeAreEarned() {
        XCTAssertEqual(makeViewModel(score: 50).nextStarTarget, 100)
        XCTAssertEqual(makeViewModel(score: 250).nextStarTarget, 300)
        XCTAssertNil(makeViewModel(score: 300).nextStarTarget)
    }

    func test_skip_jumpsToTheEndOfTheReveal() {
        let opened = Date(timeIntervalSince1970: 1_000)
        let viewModel = makeViewModel(score: 250, openedAt: opened)
        let now = opened.addingTimeInterval(0.2)

        viewModel.skip(now: now)

        XCTAssertEqual(viewModel.timeline.revealedStars(at: viewModel.elapsed(at: now)), 2)
        XCTAssertEqual(viewModel.timeline.displayedScore(at: viewModel.elapsed(at: now)), 250)
    }

    func test_skip_afterTheRevealFinished_changesNothing() {
        let opened = Date(timeIntervalSince1970: 1_000)
        let viewModel = makeViewModel(score: 250, openedAt: opened)

        viewModel.skip(now: opened.addingTimeInterval(60))

        XCTAssertEqual(viewModel.openedAt, opened)
    }
}

@MainActor
final class GameResultsFlowTests: XCTestCase {

    func test_roundEnd_producesResults_andRestartClearsThem() {
        let viewModel = GameViewModel.makeGameOverSample(
            scoreViewModel: ScoreViewModel(userDefaults: makeIsolatedUserDefaults()),
            audioManager: makeSilentAudioManager(),
            hits: 2
        )

        XCTAssertEqual(viewModel.results?.summary.endReason, .outOfHearts)
        XCTAssertEqual(viewModel.results?.summary.finalScore, viewModel.scoreViewModel.points)

        viewModel.restart()

        XCTAssertNil(viewModel.results)
    }
}
