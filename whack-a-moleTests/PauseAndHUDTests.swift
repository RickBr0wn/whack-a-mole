import XCTest
@testable import whack_a_mole

@MainActor
final class PauseTests: XCTestCase {

    private var clock: ManualFrameClock!
    private var loop: GameLoop!
    private let spot = GridPosition(column: 1, row: 1)

    override func setUp() {
        super.setUp()
        clock = ManualFrameClock()
        loop = GameLoop(clock: clock)
    }

    private func makeViewModel() -> GameViewModel {
        GameViewModel(
            scoreViewModel: ScoreViewModel(userDefaults: makeIsolatedUserDefaults()),
            audioManager: makeSilentAudioManager(),
            configuration: GameEngine.Configuration(spawnInterval: 1_000, perfectWindow: 0),
            loop: loop
        )
    }

    func test_pause_whilePlaying_pausesTheRoundAndTheLoop() {
        let viewModel = makeViewModel()
        viewModel.start()

        viewModel.pause()

        XCTAssertTrue(viewModel.isPaused)
        XCTAssertTrue(loop.isPaused)
    }

    func test_pausedRound_ignoresTaps() {
        let viewModel = makeViewModel()
        viewModel.start()
        viewModel.spawnMole(at: spot)
        viewModel.pause()

        viewModel.handleTap(at: spot)

        XCTAssertEqual(viewModel.scoreViewModel.points, 0)
        XCTAssertNil(viewModel.lastStrike)
    }

    func test_pausedRound_clockStandsStill() {
        let viewModel = makeViewModel()
        viewModel.start()
        let before = viewModel.timerDisplay
        viewModel.pause()

        clock.currentTime += 5
        loop.processFrame()

        XCTAssertEqual(viewModel.timerDisplay, before)
    }

    func test_resume_continuesTheRound_withoutCountingPausedTime() {
        let viewModel = makeViewModel()
        viewModel.start()
        viewModel.pause()
        clock.currentTime += 30

        viewModel.resume()
        clock.currentTime += 0.1
        loop.processFrame()

        XCTAssertFalse(viewModel.isPaused)
        XCTAssertEqual(viewModel.timerDisplay.timeRemaining ?? 0, GameConstants.roundDuration - 0.1, accuracy: 1e-6)
    }

    func test_resumedRound_acceptsTapsAgain() {
        let viewModel = makeViewModel()
        viewModel.start()
        viewModel.spawnMole(at: spot)
        viewModel.pause()
        viewModel.resume()

        viewModel.handleTap(at: spot)

        XCTAssertEqual(viewModel.scoreViewModel.points, GameConstants.basePointsPerHit)
    }

    func test_cannotPause_beforeTheRoundStarts_orAfterItEnds() {
        let idle = makeViewModel()
        idle.pause()
        XCTAssertFalse(idle.isPaused)

        let over = GameViewModel.makeGameOverSample(
            scoreViewModel: ScoreViewModel(userDefaults: makeIsolatedUserDefaults()),
            audioManager: makeSilentAudioManager(),
            hits: 1
        )
        over.pause()
        XCTAssertFalse(over.isPaused)
    }

    func test_restart_fromPause_startsAFreshUnpausedRound() {
        let viewModel = makeViewModel()
        viewModel.start()
        viewModel.spawnMole(at: spot)
        viewModel.handleTap(at: spot)
        viewModel.pause()

        viewModel.restart()

        XCTAssertFalse(viewModel.isPaused)
        XCTAssertEqual(viewModel.state, .playing)
        XCTAssertEqual(viewModel.scoreViewModel.points, 0)
    }

    func test_stop_clearsPause() {
        let viewModel = makeViewModel()
        viewModel.start()
        viewModel.pause()

        viewModel.stop()

        XCTAssertFalse(viewModel.isPaused)
    }
}

final class HUDFormattingTests: XCTestCase {

    private let british = Locale(identifier: "en_GB")

    func test_score_isGroupedInThousands() {
        XCTAssertEqual(HUDFormatting.score(0, locale: british), "0")
        XCTAssertEqual(HUDFormatting.score(950, locale: british), "950")
        XCTAssertEqual(HUDFormatting.score(12_450, locale: british), "12,450")
        XCTAssertEqual(HUDFormatting.score(1_234_567, locale: british), "1,234,567")
    }

    func test_multiplierBadge_isHiddenAtTimesOne() {
        XCTAssertEqual(MultiplierBadgeStyle(multiplier: 1), .hidden)
        XCTAssertEqual(MultiplierBadgeStyle(multiplier: 0), .hidden)
    }

    func test_multiplierBadge_heatsUpWithEachTier() {
        XCTAssertEqual(MultiplierBadgeStyle(multiplier: 2), .warm)
        XCTAssertEqual(MultiplierBadgeStyle(multiplier: 3), .hot)
        XCTAssertEqual(MultiplierBadgeStyle(multiplier: 4), .blazing)
        XCTAssertTrue(MultiplierBadgeStyle.blazing.glows)
        XCTAssertFalse(MultiplierBadgeStyle.hot.glows)
        XCTAssertNotEqual(MultiplierBadgeStyle.warm.fill, MultiplierBadgeStyle.hot.fill)
    }
}

final class PausedDebugScreenTests: XCTestCase {

    func test_pausedScreen_isAvailable() {
        XCTAssertEqual(DebugLaunchOptions(environment: ["DEBUG_SCREEN": "paused"]).screen, .paused)
    }
}
