import XCTest
@testable import whack_a_mole

final class EscapeMeterTests: XCTestCase {

    func test_countsEscapes_towardTheNextHeart() {
        XCTAssertEqual(EscapeMeter(penalisedEscapes: 3, perHeart: 5).escapes, 3)
        XCTAssertEqual(EscapeMeter(penalisedEscapes: 5, perHeart: 5).escapes, 0, "a full meter costs a heart and starts again")
        XCTAssertEqual(EscapeMeter(penalisedEscapes: 7, perHeart: 5).escapes, 2)
    }

    func test_warns_whenOneMoreEscapeCostsAHeart() {
        XCTAssertTrue(EscapeMeter(penalisedEscapes: 4, perHeart: 5).isOneAway)
        XCTAssertFalse(EscapeMeter(penalisedEscapes: 3, perHeart: 5).isOneAway)
    }

    func test_endless_hasItsOwnStarTargets() {
        XCTAssertEqual(ModeRules.endless.thresholds, .endless)
        XCTAssertGreaterThan(StarThresholds.endless.one, StarThresholds.standard.one)
    }
}

@MainActor
final class EndlessModeTests: XCTestCase {

    private func makeStore() -> (ProfileStore, URL) {
        makeTemporaryProfileStore()
    }

    private func makeRouter(store: ProfileStore) -> AppRouter {
        AppRouter(
            loadingViewModel: LoadingViewModel(duration: 0.05, tickInterval: 0.01),
            audioManager: makeSilentAudioManager(),
            profileStore: store
        )
    }

    func test_escapeMeter_onlyShowsInEndless() {
        let endless = GameViewModel(rules: .endless, scoreViewModel: ScoreViewModel(), audioManager: makeSilentAudioManager())
        let classic = GameViewModel(rules: .classic, scoreViewModel: ScoreViewModel(), audioManager: makeSilentAudioManager())

        XCTAssertEqual(endless.escapeMeter, EscapeMeter(penalisedEscapes: 0, perHeart: 5))
        XCTAssertNil(classic.escapeMeter)
    }

    func test_startEndless_playsEndless_withNoClock() {
        let (store, directory) = makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        let router = makeRouter(store: store)
        router.finishLoading()

        router.startEndless()

        XCTAssertEqual(router.gameViewModel?.mode, .endless)
        XCTAssertNil(router.gameViewModel?.timerDisplay.timeRemaining)
    }

    func test_eachMode_tracksItsOwnBest() async {
        let (store, directory) = makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        await store.update {
            $0.recordBest(9_000, for: .classic)
            $0.recordBest(30_000, for: .endless)
        }
        let router = makeRouter(store: store)
        await router.runLaunchSequence()

        router.startEndless()
        XCTAssertEqual(router.scoreViewModel.highScore, 30_000)

        router.startGame()
        XCTAssertEqual(router.scoreViewModel.highScore, 9_000)
    }

    func test_aNewBestInEndless_isSavedToEndless_notClassic() async {
        let (store, directory) = makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        await store.update { $0.recordBest(9_000, for: .classic) }
        let router = makeRouter(store: store)
        await router.runLaunchSequence()
        router.startEndless()
        let game = try! XCTUnwrap(router.gameViewModel)

        game.spawnMole(at: GridPosition(column: 0, row: 0))
        game.handleTap(at: GridPosition(column: 0, row: 0))

        XCTAssertEqual(router.profile.best(for: .endless), game.scoreViewModel.points)
        XCTAssertEqual(router.profile.best(for: .classic), 9_000)
        router.returnToMenu()
        XCTAssertEqual(router.menuViewModel?.bestText(for: .classic), "BEST 9,000")
    }

    func test_leavingEndless_goesBackToTheMenu() {
        let (store, directory) = makeStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        let router = makeRouter(store: store)
        router.finishLoading()
        router.startEndless()

        router.exitGame()

        XCTAssertEqual(router.screen, .menu)
    }
}
