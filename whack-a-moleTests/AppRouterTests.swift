import XCTest
@testable import whack_a_mole

@MainActor
final class AppRouterTests: XCTestCase {

    private var loops: [GameLoop] = []

    override func tearDown() {
        loops.forEach { $0.stop() }
        loops = []
        super.tearDown()
    }

    private func makeRouter(loadingDuration: TimeInterval = 1.5) -> AppRouter {
        AppRouter(
            loadingViewModel: LoadingViewModel(duration: loadingDuration, tickInterval: 0.01),
            audioManager: makeSilentAudioManager(),
            scoreViewModel: ScoreViewModel(),
            profileStore: makeTemporaryProfileStore().0,
            makeGameViewModel: { [unowned self] _, scoreViewModel, audioManager, _, _ in
                let loop = GameLoop(clock: ManualFrameClock())
                self.loops.append(loop)
                return GameViewModel(scoreViewModel: scoreViewModel, audioManager: audioManager, loop: loop)
            }
        )
    }

    func test_init_startsOnLoading_withNoMenuOrGame() {
        let router = makeRouter()

        XCTAssertEqual(router.screen, .loading)
        XCTAssertNil(router.menuViewModel)
        XCTAssertNil(router.gameViewModel)
    }

    func test_finishLoading_showsMenu() {
        let router = makeRouter()

        router.finishLoading()

        XCTAssertEqual(router.screen, .menu)
        XCTAssertNotNil(router.menuViewModel)
    }

    func test_finishLoading_isIgnored_onceLeftLoading() {
        let router = makeRouter()
        router.finishLoading()
        router.startGame()

        router.finishLoading()

        XCTAssertEqual(router.screen, .game)
    }

    func test_runLaunchSequence_completesLoading_thenShowsMenu() async {
        let router = makeRouter(loadingDuration: 0.05)

        await router.runLaunchSequence()

        XCTAssertTrue(router.loadingViewModel.isComplete)
        XCTAssertEqual(router.screen, .menu)
    }

    func test_startGame_showsPlayingGame() {
        let router = makeRouter()
        router.finishLoading()

        router.startGame()

        XCTAssertEqual(router.screen, .game)
        XCTAssertEqual(router.gameViewModel?.state, .playing)
    }

    func test_startGame_again_stopsThePreviousGame() {
        let router = makeRouter()
        router.finishLoading()
        router.startGame()
        let firstGame = router.gameViewModel

        router.startGame()

        XCTAssertEqual(firstGame?.state, .idle)
        XCTAssertFalse(router.gameViewModel === firstGame)
        XCTAssertEqual(router.gameViewModel?.state, .playing)
    }

    func test_returnToMenu_stopsGame_andShowsMenu() {
        let router = makeRouter()
        router.finishLoading()
        router.startGame()
        let game = router.gameViewModel

        router.returnToMenu()

        XCTAssertEqual(router.screen, .menu)
        XCTAssertNil(router.gameViewModel)
        XCTAssertEqual(game?.state, .idle)
        XCTAssertFalse(loops.contains { $0.isRunning })
    }

    func test_returnToMenu_keepsTheSameMenuViewModel() {
        let router = makeRouter()
        router.finishLoading()
        let menu = router.menuViewModel
        router.startGame()

        router.returnToMenu()

        XCTAssertTrue(router.menuViewModel === menu)
    }

    func test_games_shareTheRoutersScore_soMenuShowsNewHighScore() {
        let router = makeRouter()
        router.finishLoading()
        router.startGame()
        let game = router.gameViewModel!
        game.spawnMole(at: GridPosition(column: 0, row: 0))
        game.handleTap(at: GridPosition(column: 0, row: 0))

        router.returnToMenu()

        XCTAssertGreaterThanOrEqual(game.scoreViewModel.points, GameConstants.basePointsPerHit)
        XCTAssertEqual(router.menuViewModel?.bestText(for: .classic), "BEST \(HUDFormatting.score(game.scoreViewModel.points))")
    }

    func test_show_displaysGivenGame() {
        let router = makeRouter()
        let sample = GameViewModel.makeGameOverSample(
            scoreViewModel: ScoreViewModel(),
            audioManager: router.audioManager,
            hits: 1
        )

        router.show(sample)

        XCTAssertEqual(router.screen, .game)
        XCTAssertTrue(router.gameViewModel === sample)
    }
}
