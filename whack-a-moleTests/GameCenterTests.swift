import XCTest
@testable import whack_a_mole

@MainActor
private final class RecordingGameCenter: GameCenterReporting {
    var scores: [(Int, GameMode)] = []
    var achievements: [Achievement] = []
    var signIn: (() -> Void)?

    func authenticate(onSignedIn: @escaping () -> Void) { signIn = onSignedIn }
    func submit(score: Int, mode: GameMode) async { scores.append((score, mode)) }
    func report(_ achievements: [Achievement]) async { self.achievements += achievements }
}

final class GameCenterIDsTests: XCTestCase {

    func test_onlyEndlessAndDaily_haveLeaderboards() {
        XCTAssertEqual(GameCenterIDs.leaderboard(for: .endless), "co.uk.rickbrown.whackamole.leaderboard.endless")
        XCTAssertEqual(GameCenterIDs.leaderboard(for: .daily), "co.uk.rickbrown.whackamole.leaderboard.daily")
        XCTAssertNil(GameCenterIDs.leaderboard(for: .classic))
    }

    func test_everyAchievement_hasAUniqueId() {
        let ids = Achievement.allCases.map(GameCenterIDs.achievement)

        XCTAssertEqual(Set(ids).count, 12)
        XCTAssertEqual(GameCenterIDs.achievement(.kingSlayer), "co.uk.rickbrown.whackamole.achievement.kingSlayer")
        XCTAssertTrue(ids.allSatisfy { $0.count <= 100 }, "App Store Connect ids are capped at 100 characters")
    }
}

@MainActor
final class GameCenterRouterTests: XCTestCase {

    private func makeRouter(_ gameCenter: RecordingGameCenter) -> (AppRouter, URL) {
        let (store, directory) = makeTemporaryProfileStore()
        let router = AppRouter(
            loadingViewModel: LoadingViewModel(duration: 0.05, tickInterval: 0.01),
            audioManager: makeSilentAudioManager(),
            profileStore: store,
            gameCenter: gameCenter
        )
        return (router, directory)
    }

    func test_aFinishedRound_submitsItsScore_andReportsUnlocks() async throws {
        let gameCenter = RecordingGameCenter()
        let (router, directory) = makeRouter(gameCenter)
        defer { try? FileManager.default.removeItem(at: directory) }
        router.finishLoading()
        router.startDaily()
        let game = try XCTUnwrap(router.gameViewModel)
        game.advance(by: RoundCountdown.standard.totalDuration + 0.1)
        game.spawnMole(at: GridPosition(column: 0, row: 0))
        game.handleTap(at: GridPosition(column: 0, row: 0))

        for _ in 0..<70 where game.state == .playing { game.advance(by: 1) }
        try await Task.sleep(for: .milliseconds(100))

        XCTAssertEqual(gameCenter.scores.map(\.1), [.daily])
        XCTAssertEqual(gameCenter.scores.first?.0, game.scoreViewModel.points)
        XCTAssertTrue(gameCenter.achievements.contains(.firstWhack))
    }

    func test_signingIn_catchesUpOnEverythingEarnedWhileSignedOut() async throws {
        let gameCenter = RecordingGameCenter()
        let (router, directory) = makeRouter(gameCenter)
        defer { try? FileManager.default.removeItem(at: directory) }
        await router.runLaunchSequence()
        router.restoreDebugAchievements()

        gameCenter.signIn?()
        try await Task.sleep(for: .milliseconds(100))

        XCTAssertEqual(Set(gameCenter.achievements), [.firstWhack, .feverPitch, .kingSlayer, .untouchable, .regular])
        XCTAssertEqual(Set(gameCenter.scores.map(\.1)), [.endless, .daily])
    }

    func test_signedOut_isTheDefault_andNothingBreaks() async {
        let (store, directory) = makeTemporaryProfileStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        let router = AppRouter(loadingViewModel: LoadingViewModel(duration: 0.05, tickInterval: 0.01), audioManager: makeSilentAudioManager(), profileStore: store)

        await router.runLaunchSequence()

        XCTAssertTrue(router.gameCenter is NoGameCenter)
        XCTAssertEqual(router.screen, .menu)
    }

    func test_theLiveService_skipsEverything_untilSignedIn() async {
        let service = GameCenterService()

        await service.submit(score: 5_000, mode: .endless)
        await service.report([.firstWhack])

        XCTAssertFalse(service.isAuthenticated)
    }
}
