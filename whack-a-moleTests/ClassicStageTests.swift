import XCTest
@testable import whack_a_mole

final class StageCatalogTests: XCTestCase {

    func test_thereAreTenStages_numberedInOrder() {
        XCTAssertEqual(StageCatalog.stages.map(\.number), Array(1...10))
        XCTAssertNil(StageCatalog.stage(11))
    }

    func test_everyStage_getsHarder_orStaysLevel() {
        for (previous, next) in zip(StageCatalog.stages, StageCatalog.stages.dropFirst()) {
            XCTAssertGreaterThanOrEqual(next.startingLevel, previous.startingLevel)
            XCTAssertLessThan(next.spawnIntervalScale, previous.spawnIntervalScale)
            XCTAssertGreaterThan(next.thresholds.one, previous.thresholds.one)
            XCTAssertGreaterThan(next.thresholds.three, previous.thresholds.three)
        }
    }

    func test_firstAndLastStage_thresholds() {
        XCTAssertEqual(StageCatalog.stage(1)?.thresholds, StarThresholds(one: 5_000, two: 12_000, three: 22_000))
        XCTAssertEqual(StageCatalog.stage(10)?.thresholds, StarThresholds(one: 14_000, two: 30_000, three: 49_000))
    }

    func test_stageRules_feedTheEngine() throws {
        let stage = try XCTUnwrap(StageCatalog.stage(7))
        let rules = stage.rules

        XCTAssertEqual(rules.mode, .classic)
        XCTAssertEqual(rules.stage, 7)
        XCTAssertEqual(rules.thresholds, stage.thresholds)
        XCTAssertEqual(rules.configuration.startingLevel, stage.startingLevel)
        XCTAssertEqual(rules.configuration.spawnInterval, GameConstants.defaultSpawnInterval * stage.spawnIntervalScale, accuracy: 1e-9)
        XCTAssertEqual(rules.configuration.roundDuration, 60)
    }

    func test_engine_opensAtTheStartingLevel() {
        var configuration = GameEngine.Configuration.standard
        configuration.startingLevel = 3
        var engine = GameEngine(configuration: configuration)

        engine.start()

        XCTAssertEqual(engine.level, 3)
        XCTAssertLessThan(engine.difficulty.spawnInterval, GameEngine(configuration: .standard).difficulty.spawnInterval)
    }
}

final class StageProgressTests: XCTestCase {

    func test_onlyStageOne_isOpen_atFirst() {
        let progress = StageProgress()

        XCTAssertTrue(progress.isUnlocked(1))
        XCTAssertFalse(progress.isUnlocked(2))
        XCTAssertEqual(progress.currentStage, 1)
    }

    func test_oneStar_unlocksTheNextStage() {
        let progress = StageProgress(stars: [1: 1])

        XCTAssertTrue(progress.isUnlocked(2))
        XCTAssertFalse(progress.isUnlocked(3))
        XCTAssertEqual(progress.currentStage, 2)
    }

    func test_zeroStars_unlocksNothing() {
        XCTAssertFalse(StageProgress(stars: [1: 0]).isUnlocked(2))
    }

    func test_stagesOutsideTheCatalog_areNeverUnlocked() {
        let allCleared = StageProgress(stars: Dictionary(uniqueKeysWithValues: (1...10).map { ($0, 3) }))

        XCTAssertFalse(allCleared.isUnlocked(0))
        XCTAssertFalse(allCleared.isUnlocked(11))
    }

    func test_currentStage_whenEverythingIsCleared_isTheLast() {
        let allCleared = StageProgress(stars: Dictionary(uniqueKeysWithValues: (1...10).map { ($0, 2) }))

        XCTAssertEqual(allCleared.currentStage, 10)
        XCTAssertEqual(allCleared.totalStars, 20)
    }

    func test_starCounts_areClampedToThree() {
        let progress = StageProgress(stars: [1: 7, 2: -1])

        XCTAssertEqual(progress.stars(for: 1), 3)
        XCTAssertEqual(progress.stars(for: 2), 0)
        XCTAssertEqual(progress.maxStars, 30)
    }

    func test_profile_keepsTheBestStarsEverEarned() {
        var profile = Profile()

        profile.recordStageStars(2, stage: 3)
        profile.recordStageStars(1, stage: 3)
        profile.recordStageStars(9, stage: 4)

        XCTAssertEqual(profile.stageStars[3], 2)
        XCTAssertEqual(profile.stageStars[4], 3)
    }
}

final class StageMapLayoutTests: XCTestCase {

    func test_points_runLeftToRight_insideTheInset() {
        let size = CGSize(width: 800, height: 300)
        let points = StageMapLayout.points(count: 10, in: size, inset: 40)

        XCTAssertEqual(points.count, 10)
        XCTAssertEqual(points.first?.x, 40)
        XCTAssertEqual(points.last?.x, 760)
        for (a, b) in zip(points, points.dropFirst()) { XCTAssertLessThan(a.x, b.x) }
        for point in points { XCTAssertTrue((40...260).contains(point.y), "\(point)") }
    }

    func test_points_startAndEndOnTheMiddleLine() {
        let points = StageMapLayout.points(count: 10, in: CGSize(width: 800, height: 300), inset: 40)

        XCTAssertEqual(points.first!.y, 150, accuracy: 1e-9)
        XCTAssertEqual(points.last!.y, 150, accuracy: 1e-6)
    }

    func test_noStages_noPoints() {
        XCTAssertTrue(StageMapLayout.points(count: 0, in: CGSize(width: 100, height: 100), inset: 10).isEmpty)
    }
}

@MainActor
final class StageMapViewModelTests: XCTestCase {

    func test_describesEachStage_forVoiceOver() {
        let viewModel = StageMapViewModel(progress: StageProgress(stars: [1: 2]))

        XCTAssertEqual(viewModel.accessibilityLabel(for: 1), "Stage 1, 2 of 3 stars")
        XCTAssertEqual(viewModel.accessibilityLabel(for: 3), "Stage 3, locked")
        XCTAssertEqual(viewModel.starsText, "2/30")
        XCTAssertEqual(viewModel.currentStage, 2)
    }
}

@MainActor
final class RouterStageTests: XCTestCase {

    private func makeRouter(store: ProfileStore, roundDuration: TimeInterval = 1) -> AppRouter {
        AppRouter(
            loadingViewModel: LoadingViewModel(duration: 0.05, tickInterval: 0.01),
            audioManager: makeSilentAudioManager(),
            scoreViewModel: ScoreViewModel(),
            profileStore: store,
            makeGameViewModel: { rules, scoreViewModel, audioManager, settings, wallet in
                var configuration = rules.configuration
                configuration.spawnInterval = 1_000
                configuration.roundDuration = roundDuration
                configuration.perfectWindow = 0
                configuration.accuracyBonusPerPercent = 0
                return GameViewModel(
                    scoreViewModel: scoreViewModel,
                    audioManager: audioManager,
                    configuration: configuration,
                    loop: GameLoop(clock: ManualFrameClock()),
                    settings: settings,
                    wallet: wallet,
                    mode: rules.mode,
                    thresholds: StarThresholds(one: 100, two: 1_000, three: 5_000),
                    stage: rules.stage
                )
            }
        )
    }

    func test_play_opensTheMap() async {
        let (store, directory) = makeTemporaryProfileStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        let router = makeRouter(store: store)
        await router.runLaunchSequence()

        router.showStageMap()

        XCTAssertEqual(router.screen, .stageMap)
        XCTAssertEqual(router.stageMapViewModel?.currentStage, 1)
    }

    func test_lockedStages_cantBeStarted() async {
        let (store, directory) = makeTemporaryProfileStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        let router = makeRouter(store: store)
        await router.runLaunchSequence()
        router.showStageMap()

        router.startStage(4)

        XCTAssertEqual(router.screen, .stageMap)
        XCTAssertNil(router.gameViewModel)
    }

    func test_clearingAStage_recordsStars_unlocksTheNext_andReturnsToTheMap() async throws {
        let (store, directory) = makeTemporaryProfileStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        let router = makeRouter(store: store)
        await router.runLaunchSequence()
        router.startStage(1)
        let game = try XCTUnwrap(router.gameViewModel)
        XCTAssertEqual(game.stage, 1)
        let spot = GridPosition(column: 1, row: 1)
        game.spawnMole(at: spot)
        game.handleTap(at: spot)

        game.advance(by: 2)
        router.exitGame()

        XCTAssertEqual(router.screen, .stageMap)
        XCTAssertEqual(router.stageProgress.stars(for: 1), 1)
        XCTAssertTrue(router.stageProgress.isUnlocked(2))
        XCTAssertEqual(router.stageMapViewModel?.currentStage, 2)
        for _ in 0..<50 where await store.load().stageStars[1] == nil {
            try await Task.sleep(for: .milliseconds(10))
        }
        let saved = await store.load().stageStars[1]
        XCTAssertEqual(saved, 1)
    }

    func test_aStageGame_usesThatStagesRules() async throws {
        let (store, directory) = makeTemporaryProfileStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        await store.update { $0.stageStars = [1: 3, 2: 3, 3: 3, 4: 3, 5: 3, 6: 3] }
        let router = makeRouter(store: store)
        await router.runLaunchSequence()

        router.startStage(7)

        let game = try XCTUnwrap(router.gameViewModel)
        XCTAssertEqual(game.stage, 7)
        XCTAssertEqual(game.level, StageCatalog.stage(7)?.startingLevel)
        game.stop()
    }

    func test_resetProgress_relocksTheMap_straightAway() async {
        let (store, directory) = makeTemporaryProfileStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        await store.update { $0.stageStars = [1: 3, 2: 2] }
        let router = makeRouter(store: store)
        await router.runLaunchSequence()
        XCTAssertTrue(router.stageProgress.isUnlocked(3))

        router.resetProgress()

        XCTAssertFalse(router.stageProgress.isUnlocked(2))
    }
}
