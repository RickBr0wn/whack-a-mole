import XCTest
@testable import whack_a_mole

@MainActor
final class GameViewModelTests: XCTestCase {

    private let topLeft = GridPosition(column: 0, row: 0)
    private let centre = GridPosition(column: 1, row: 1)

    private var clock: ManualFrameClock!
    private var loop: GameLoop!

    override func setUp() {
        super.setUp()
        clock = ManualFrameClock()
        loop = GameLoop(clock: clock)
    }

    override func tearDown() {
        loop.stop()
        super.tearDown()
    }

    private func makeViewModel(
        highScore: Int = 0,
        configuration: GameEngine.Configuration = GameEngine.Configuration(spawnInterval: 1_000, perfectWindow: 0, accuracyBonusPerPercent: 0)
    ) -> GameViewModel {
        let scoreViewModel = ScoreViewModel(score: ScoreModel(highScore: highScore), userDefaults: makeIsolatedUserDefaults())
        return GameViewModel(
            scoreViewModel: scoreViewModel,
            audioManager: makeSilentAudioManager(),
            configuration: configuration,
            generator: SeededGenerator(seed: 3),
            loop: loop
        )
    }

    // MARK: - Lifecycle

    func test_start_transitionsToPlaying_andRunsLoop() {
        let viewModel = makeViewModel()

        viewModel.start()

        XCTAssertEqual(viewModel.state, .playing)
        XCTAssertTrue(loop.isRunning)
    }

    func test_start_doesNothing_whenAlreadyPlaying() {
        let viewModel = makeViewModel()
        viewModel.start()
        viewModel.spawnMole(at: topLeft)

        viewModel.start()

        XCTAssertEqual(viewModel.moles.count, 1)
    }

    func test_start_resetsScoreLeftOverFromPreviousGame() {
        let viewModel = makeViewModel()
        viewModel.start()
        viewModel.spawnMole(at: topLeft)
        viewModel.handleTap(at: topLeft)
        viewModel.advance(by: GameConstants.hitStopOnHit)
        loseAllHearts(viewModel)

        viewModel.start()

        XCTAssertEqual(viewModel.scoreViewModel.points, 0)
        XCTAssertEqual(viewModel.scoreViewModel.highScore, GameConstants.basePointsPerHit)
    }

    func test_stop_resetsToIdle_clearsBoard_andStopsLoop() {
        let viewModel = makeViewModel()
        viewModel.start()
        viewModel.spawnMole(at: topLeft)
        viewModel.spawnBomb(at: centre)

        viewModel.stop()

        XCTAssertEqual(viewModel.state, .idle)
        XCTAssertTrue(viewModel.moles.isEmpty)
        XCTAssertTrue(viewModel.bombs.isEmpty)
        XCTAssertFalse(loop.isRunning)
    }

    func test_restart_resetsBoardLevelAndScore_butKeepsHighScore() {
        let viewModel = makeViewModel()
        viewModel.start()
        viewModel.spawnMole(at: topLeft)
        viewModel.handleTap(at: topLeft)
        viewModel.advance(by: GameConstants.levelUpInterval)
        let highScore = viewModel.scoreViewModel.highScore

        viewModel.restart()

        XCTAssertEqual(viewModel.state, .playing)
        XCTAssertTrue(viewModel.moles.isEmpty)
        XCTAssertEqual(viewModel.level, 1)
        XCTAssertEqual(viewModel.scoreViewModel.points, 0)
        XCTAssertEqual(viewModel.scoreViewModel.combo, 0)
        XCTAssertEqual(viewModel.scoreViewModel.highScore, highScore)
    }

    func test_restart_leavesNoStaleTimers_thatBreakTheNewGamesCombo() {
        let viewModel = makeViewModel()
        viewModel.start()
        viewModel.spawnMole(at: topLeft)
        viewModel.restart()
        viewModel.spawnMole(at: centre)
        viewModel.handleTap(at: centre)

        viewModel.advance(by: GameConstants.defaultMoleVisibleDuration + 0.3)

        XCTAssertEqual(viewModel.scoreViewModel.combo, 1)
    }

    // MARK: - Loop

    func test_loopFrames_advanceGameTime() {
        let viewModel = makeViewModel()
        viewModel.start()

        clock.currentTime += 0.1
        loop.processFrame()
        clock.currentTime += 0.1
        loop.processFrame()

        XCTAssertEqual(viewModel.elapsedTime, 0.2, accuracy: 0.0001)
    }

    func test_advance_spawnsFromEngine_andCreatesOccupantViewModels() {
        let viewModel = makeViewModel(configuration: GameEngine.Configuration(spawnInterval: 0.5, spawnTable: .uniform(.shares())))
        viewModel.start()

        viewModel.advance(by: 0.5)

        guard let mole = viewModel.moles.first else { return XCTFail("Expected a spawned mole") }
        XCTAssertTrue(viewModel.moleViewModel(for: mole) === viewModel.moleViewModel(for: mole))
    }

    // MARK: - Occupant view models

    func test_moleViewModel_returnsSameCachedInstance_forSpawnedMole() {
        let viewModel = makeViewModel()
        viewModel.start()
        viewModel.spawnMole(at: topLeft)
        let mole = viewModel.moles[0]

        XCTAssertTrue(viewModel.moleViewModel(for: mole) === viewModel.moleViewModel(for: mole))
    }

    func test_bombViewModel_returnsSameCachedInstance_forSpawnedBomb() {
        let viewModel = makeViewModel()
        viewModel.start()
        viewModel.spawnBomb(at: centre)
        let bomb = viewModel.bombs[0]

        XCTAssertTrue(viewModel.bombViewModel(for: bomb) === viewModel.bombViewModel(for: bomb))
    }

    func test_removedMole_dropsItsCachedViewModel() {
        let viewModel = makeViewModel()
        viewModel.start()
        viewModel.spawnMole(at: topLeft)
        let mole = viewModel.moles[0]
        let cached = viewModel.moleViewModel(for: mole)

        viewModel.advance(by: mole.visibleDuration)

        XCTAssertFalse(viewModel.moleViewModel(for: mole) === cached)
    }

    // MARK: - Taps

    func test_tapOnMole_marksMoleViewModelHit_updatesScore_andPopsPoints() {
        let viewModel = makeViewModel()
        viewModel.start()
        viewModel.spawnMole(at: topLeft)
        let moleViewModel = viewModel.moleViewModel(for: viewModel.moles[0])

        viewModel.handleTap(at: topLeft)

        XCTAssertTrue(moleViewModel.isHit)
        XCTAssertEqual(viewModel.scoreViewModel.points, GameConstants.basePointsPerHit)
        XCTAssertEqual(viewModel.scoreViewModel.combo, 1)
        XCTAssertEqual(viewModel.lastPop?.position, topLeft)
        XCTAssertEqual(viewModel.lastPop?.points, GameConstants.basePointsPerHit)
        XCTAssertTrue(ComicWord.hitWords.contains(viewModel.lastPop?.word ?? .miss))
    }

    func test_tapOnHatMole_firstTapCracksMoleViewModel() {
        let viewModel = makeViewModel()
        viewModel.start()
        viewModel.spawnMole(at: topLeft, wearsHat: true)
        let moleViewModel = viewModel.moleViewModel(for: viewModel.moles[0])

        viewModel.handleTap(at: topLeft)

        XCTAssertTrue(moleViewModel.isCracked)
        XCTAssertFalse(moleViewModel.isHit)
        XCTAssertEqual(viewModel.lastPop?.word, .clank)
        XCTAssertNil(viewModel.lastPop?.points)
    }

    func test_tapOnEmptyHole_breaksCombo() {
        let viewModel = makeViewModel()
        viewModel.start()
        viewModel.spawnMole(at: topLeft)
        viewModel.handleTap(at: topLeft)

        viewModel.handleTap(at: centre)

        XCTAssertEqual(viewModel.scoreViewModel.combo, 0)
    }

    func test_tapOnBomb_explodesBombViewModel_andCostsAHeart() {
        let viewModel = makeViewModel()
        viewModel.start()
        viewModel.spawnBomb(at: centre)
        let bombViewModel = viewModel.bombViewModel(for: viewModel.bombs[0])
        viewModel.advance(by: GameConstants.bombRiseDuration)

        viewModel.handleTap(at: centre)

        XCTAssertTrue(bombViewModel.isExploded)
        XCTAssertEqual(viewModel.hearts, GameConstants.startingHearts - 1)
        XCTAssertEqual(viewModel.state, .playing)
        XCTAssertTrue(loop.isRunning)
    }

    func test_losingAllHearts_endsGame_andStopsLoop() {
        let viewModel = makeViewModel()
        viewModel.start()

        loseAllHearts(viewModel)

        XCTAssertEqual(viewModel.hearts, 0)
        XCTAssertEqual(viewModel.state, .gameOver)
        XCTAssertFalse(loop.isRunning)
    }

    private func loseAllHearts(_ viewModel: GameViewModel) {
        let spots = [GridPosition(column: 2, row: 2), GridPosition(column: 0, row: 2), GridPosition(column: 2, row: 0)]
        for spot in spots.prefix(GameConstants.startingHearts) {
            viewModel.spawnBomb(at: spot)
            viewModel.advance(by: GameConstants.bombRiseDuration + GameConstants.hitStopOnBomb)
            viewModel.handleTap(at: spot)
        }
    }

    func test_scoreViewModel_persistsNewHighScore() {
        let defaults = makeIsolatedUserDefaults()
        let viewModel = GameViewModel(
            scoreViewModel: ScoreViewModel(userDefaults: defaults),
            audioManager: makeSilentAudioManager(),
            configuration: GameEngine.Configuration(spawnInterval: 1_000, perfectWindow: 0),
            loop: loop
        )
        viewModel.start()
        viewModel.spawnMole(at: topLeft)

        viewModel.handleTap(at: topLeft)

        XCTAssertEqual(defaults.integer(forKey: "highScore"), GameConstants.basePointsPerHit)
    }

    // MARK: - Samples

    func test_gameOverSample_hasScore_andIsOver() {
        let viewModel = GameViewModel.makeGameOverSample(
            scoreViewModel: ScoreViewModel(userDefaults: makeIsolatedUserDefaults()),
            audioManager: makeSilentAudioManager(),
            hits: 3
        )

        let hitPoints = 3 * (GameConstants.basePointsPerHit + GameConstants.perfectBonus)
        let accuracyBonus = 50 * GameConstants.accuracyBonusPerPercent
        XCTAssertEqual(viewModel.state, .gameOver)
        XCTAssertEqual(viewModel.roundSummary.stats.accuracyPercent, 50)
        XCTAssertEqual(viewModel.scoreViewModel.points, hitPoints + accuracyBonus)
    }
}

@MainActor
final class GameViewModelStrikeTests: XCTestCase {

    private func makeViewModel() -> GameViewModel {
        GameViewModel(
            scoreViewModel: ScoreViewModel(userDefaults: makeIsolatedUserDefaults()),
            audioManager: makeSilentAudioManager(),
            loop: GameLoop(clock: ManualFrameClock())
        )
    }

    func test_tap_recordsAStrike_withItsTouch() {
        let viewModel = makeViewModel()
        viewModel.start()

        viewModel.handleTap(at: GridPosition(column: 1, row: 2), touch: CGPoint(x: 0.3, y: 0.6))

        XCTAssertEqual(viewModel.lastStrike?.position, GridPosition(column: 1, row: 2))
        XCTAssertEqual(viewModel.lastStrike?.touch, CGPoint(x: 0.3, y: 0.6))
    }

    func test_eachTap_isANewStrike() {
        let viewModel = makeViewModel()
        viewModel.start()

        viewModel.handleTap(at: GridPosition(column: 0, row: 0))
        let first = viewModel.lastStrike?.id
        viewModel.handleTap(at: GridPosition(column: 0, row: 0))

        XCTAssertNotEqual(viewModel.lastStrike?.id, first)
    }

    func test_noStrike_whenNotPlaying() {
        let viewModel = makeViewModel()

        viewModel.handleTap(at: GridPosition(column: 0, row: 0))

        XCTAssertNil(viewModel.lastStrike)
    }
}
