import XCTest
@testable import whack_a_mole

final class RoundCountdownTests: XCTestCase {

    private let countdown = RoundCountdown(count: 3, beatDuration: 1, whackDuration: 0.5)

    func test_beats_countDownThenWhack() {
        XCTAssertEqual(countdown.beat(at: 0), .number(3))
        XCTAssertEqual(countdown.beat(at: 1.5), .number(2))
        XCTAssertEqual(countdown.beat(at: 2.99), .number(1))
        XCTAssertEqual(countdown.beat(at: 3), .whack)
        XCTAssertNil(countdown.beat(at: 3.5))
    }

    func test_holdsTheEngine_onlyDuringTheNumbers() {
        XCTAssertTrue(countdown.holdsEngine(at: 2.9))
        XCTAssertFalse(countdown.holdsEngine(at: 3))
    }

    func test_beatProgress_runsZeroToOne_withinEachBeat() {
        XCTAssertEqual(countdown.beatProgress(at: 1.25), 0.25, accuracy: 1e-9)
        XCTAssertEqual(countdown.beatProgress(at: 3.25), 0.5, accuracy: 1e-9)
    }

    func test_none_hasNoBeats() {
        XCTAssertEqual(RoundCountdown.none.totalDuration, 0)
        XCTAssertNil(RoundCountdown.none.beat(at: 0))
    }

    func test_motion_slamsInBig_settles_thenFades() {
        XCTAssertEqual(CountdownMotion.scale(progress: 0), 1.8, accuracy: 1e-9)
        XCTAssertEqual(CountdownMotion.scale(progress: 0.5), 1, accuracy: 1e-9)
        XCTAssertEqual(CountdownMotion.opacity(progress: 0.5), 1)
        XCTAssertEqual(CountdownMotion.opacity(progress: 1), 0, accuracy: 1e-9)
    }
}

@MainActor
final class GameCountdownTests: XCTestCase {

    private func makeViewModel() -> GameViewModel {
        GameViewModel(
            scoreViewModel: ScoreViewModel(userDefaults: makeIsolatedUserDefaults()),
            audioManager: makeSilentAudioManager(),
            configuration: GameEngine.Configuration(spawnInterval: 0.5, perfectWindow: 0, accuracyBonusPerPercent: 0),
            generator: SeededGenerator(seed: 3),
            loop: GameLoop(clock: ManualFrameClock()),
            countdown: RoundCountdown(count: 3, beatDuration: 1, whackDuration: 0.5)
        )
    }

    func test_engineIsHeld_duringTheNumbers() {
        let viewModel = makeViewModel()
        viewModel.start()

        viewModel.advance(by: 2.9)

        XCTAssertEqual(viewModel.countdownBeat, .number(1))
        XCTAssertTrue(viewModel.isCountingDown)
        XCTAssertEqual(viewModel.elapsedTime, 0)
        XCTAssertTrue(viewModel.moles.isEmpty)
    }

    func test_engineStarts_onWhack_withOnlyTheLeftoverTime() {
        let viewModel = makeViewModel()
        viewModel.start()

        viewModel.advance(by: 3.2)

        XCTAssertEqual(viewModel.countdownBeat, .whack)
        XCTAssertFalse(viewModel.isCountingDown)
        XCTAssertEqual(viewModel.elapsedTime, 0.2, accuracy: 1e-9)
    }

    func test_countdownClears_afterWhack() {
        let viewModel = makeViewModel()
        viewModel.start()

        viewModel.advance(by: 3.6)

        XCTAssertNil(viewModel.countdownBeat)
        XCTAssertNil(viewModel.countdownElapsed)
    }

    func test_tapsAreIgnored_whileCountingDown() {
        let viewModel = makeViewModel()
        viewModel.start()
        let spot = GridPosition(column: 1, row: 1)
        viewModel.spawnMole(at: spot)

        viewModel.handleTap(at: spot)

        XCTAssertEqual(viewModel.scoreViewModel.points, 0)
    }

    func test_restart_runsTheCountdownAgain() {
        let viewModel = makeViewModel()
        viewModel.start()
        viewModel.advance(by: 5)

        viewModel.restart()

        XCTAssertEqual(viewModel.countdownBeat, .number(3))
    }

    func test_noCountdown_startsPlayImmediately() {
        let viewModel = GameViewModel(
            scoreViewModel: ScoreViewModel(userDefaults: makeIsolatedUserDefaults()),
            audioManager: makeSilentAudioManager(),
            loop: GameLoop(clock: ManualFrameClock())
        )
        viewModel.start()

        viewModel.advance(by: 0.5)

        XCTAssertNil(viewModel.countdownBeat)
        XCTAssertEqual(viewModel.elapsedTime, 0.5, accuracy: 1e-9)
    }
}
