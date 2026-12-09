import XCTest
@testable import whack_a_mole

final class AchievementEvaluatorTests: XCTestCase {

    private let today = DailyDate(year: 2026, month: 12, day: 9)

    private func summary(_ configure: (inout RoundStats) -> Void = { _ in }, score: Int = 5_000, reason: RoundEndReason = .timeUp) -> RoundSummary {
        var stats = RoundStats()
        configure(&stats)
        return RoundSummary(finalScore: score, previousBest: 0, stats: stats, endReason: reason)
    }

    private func earned(_ summary: RoundSummary, mode: GameMode = .classic, profile: Profile = Profile()) -> Set<Achievement> {
        Set(AchievementEvaluator.unlocked(by: summary, mode: mode, profile: profile, today: today))
    }

    func test_thereAreTwelve_withUniqueIds() {
        XCTAssertEqual(Achievement.allCases.count, 12)
        XCTAssertEqual(Set(Achievement.allCases.map(\.id)).count, 12)
        XCTAssertEqual(Set(Achievement.allCases.map(\.title)).count, 12)
    }

    func test_aRoundWithNoHits_earnsNothing() {
        XCTAssertEqual(earned(summary(reason: .outOfHearts)), [])
    }

    func test_firstWhack_andUntouchable_fromAClean60Seconds() {
        let round = summary { $0.molesHit = 12 }

        XCTAssertEqual(earned(round), [.firstWhack, .untouchable])
    }

    func test_untouchable_needsNoHeartsLost_andNotEndless() {
        XCTAssertFalse(earned(summary { $0.molesHit = 5; $0.heartsLost = 1 }).contains(.untouchable))
        XCTAssertFalse(earned(summary { $0.molesHit = 5 }, mode: .endless).contains(.untouchable))
        XCTAssertTrue(earned(summary { $0.molesHit = 5 }, mode: .daily).contains(.untouchable))
    }

    func test_inRoundFeats() {
        XCTAssertTrue(earned(summary { $0.fevers = 1 }).contains(.feverPitch))
        XCTAssertTrue(earned(summary { $0.bestCombo = 50 }).contains(.halfCentury))
        XCTAssertFalse(earned(summary { $0.bestCombo = 49 }).contains(.halfCentury))
        XCTAssertTrue(earned(summary { $0.perfects = 10 }).contains(.perfectionist))
        XCTAssertTrue(earned(summary { $0.bossDefeated = true }).contains(.kingSlayer))
    }

    func test_sharpshooter_needsEveryTapToLand_overThirty() {
        XCTAssertTrue(earned(summary { $0.totalTaps = 30; $0.successfulTaps = 30 }).contains(.sharpshooter))
        XCTAssertFalse(earned(summary { $0.totalTaps = 29; $0.successfulTaps = 29 }).contains(.sharpshooter))
        XCTAssertFalse(earned(summary { $0.totalTaps = 40; $0.successfulTaps = 39 }).contains(.sharpshooter))
    }

    func test_survivor_isEndlessOnly() {
        XCTAssertTrue(earned(summary(score: 40_000), mode: .endless).contains(.survivor))
        XCTAssertFalse(earned(summary(score: 90_000), mode: .classic).contains(.survivor))
    }

    func test_profileFeats() {
        var profile = Profile()
        profile.stats.molesWhacked = 1_000
        for stage in StageCatalog.stages { profile.stageStars[stage.number] = 3 }
        for offset in -6...0 { profile.daily.record(100, on: today.adding(days: offset)) }
        profile.ownedHammers = Set(HammerCatalog.all.map(\.id))

        XCTAssertEqual(Set(AchievementEvaluator.unlocked(by: profile, today: today)), [.moleMauler, .starCollector, .regular, .hammerCollector])
    }

    func test_starCollector_needsThreeStarsOnEveryStage() {
        var profile = Profile()
        for stage in StageCatalog.stages { profile.stageStars[stage.number] = 3 }
        profile.stageStars[10] = 2

        XCTAssertFalse(AchievementEvaluator.unlocked(by: profile, today: today).contains(.starCollector))
    }

    func test_alreadyUnlocked_isNeverAnnouncedAgain() {
        var profile = Profile()
        profile.unlock([.firstWhack])

        XCTAssertFalse(earned(summary { $0.molesHit = 3 }, profile: profile).contains(.firstWhack))
    }

    func test_theEngine_countsFevers_andHeartsLost() {
        var engine = GameEngine(configuration: GameEngine.Configuration(spawnInterval: 1_000, roundDuration: 60), generator: SeededGenerator(seed: 3))
        engine.start()
        _ = engine.spawnBomb(at: GridPosition(column: 0, row: 0))
        _ = engine.advance(by: GameConstants.bombRiseDuration + 0.01)
        _ = engine.tap(at: GridPosition(column: 0, row: 0))
        for index in 0..<GameConstants.feverComboStep {
            let position = GridPosition(column: index % 3, row: 1 + (index / 3) % 2)
            _ = engine.spawnMole(at: position)
            _ = engine.tap(at: position)
            _ = engine.advance(by: 0.5)
        }

        XCTAssertEqual(engine.stats.heartsLost, 1)
        XCTAssertEqual(engine.stats.fevers, 1)
    }
}

@MainActor
final class AchievementRouterTests: XCTestCase {

    private func makeRouter() -> (AppRouter, URL) {
        let (store, directory) = makeTemporaryProfileStore()
        let router = AppRouter(
            loadingViewModel: LoadingViewModel(duration: 0.05, tickInterval: 0.01),
            audioManager: makeSilentAudioManager(),
            profileStore: store
        )
        return (router, directory)
    }

    func test_finishingARound_unlocks_andQueuesToasts() {
        let (router, directory) = makeRouter()
        defer { try? FileManager.default.removeItem(at: directory) }
        router.finishLoading()
        router.startDaily()
        let game = try! XCTUnwrap(router.gameViewModel)
        game.advance(by: RoundCountdown.standard.totalDuration + 0.1)
        game.spawnMole(at: GridPosition(column: 0, row: 0))
        game.handleTap(at: GridPosition(column: 0, row: 0))

        for _ in 0..<70 where game.state == .playing { game.advance(by: 1) }

        XCTAssertTrue(router.profile.hasUnlocked(.firstWhack))
        XCTAssertEqual(router.achievementToasts.first, .firstWhack)
        router.dismissAchievementToast()
        XCTAssertFalse(router.achievementToasts.contains(.firstWhack))
    }

    func test_buyingTheLastHammer_unlocksToolShed() async {
        let (router, directory) = makeRouter()
        defer { try? FileManager.default.removeItem(at: directory) }
        await router.runLaunchSequence()
        router.restoreDebugShop()
        let missing = HammerCatalog.all.filter { !router.profile.owns($0) }
        router.restoreDebugCoins(100_000)

        for hammer in missing { _ = router.buyHammer(hammer) }

        XCTAssertEqual(router.achievementToasts, [.hammerCollector])
    }

    @MainActor
    func test_theAchievementsScreen_countsWhatsUnlocked() {
        let viewModel = AchievementsViewModel.preview

        XCTAssertEqual(viewModel.progressText, "5/12")
        XCTAssertTrue(viewModel.isUnlocked(.kingSlayer))
        XCTAssertFalse(viewModel.isUnlocked(.survivor))
    }
}
