import XCTest
@testable import whack_a_mole

@MainActor
final class WalletTests: XCTestCase {

    func test_deposit_addsUp_andIgnoresNegatives() {
        let wallet = Wallet(coins: 10)

        wallet.deposit(25)
        wallet.deposit(-100)

        XCTAssertEqual(wallet.coins, 35)
    }

    func test_restore_replacesTheBalance_neverBelowZero() {
        let wallet = Wallet(coins: 500)

        wallet.restore(-3)

        XCTAssertEqual(wallet.coins, 0)
    }
}

final class CoinFlightTests: XCTestCase {

    func test_bigPayouts_flyAtMostEightCoins() {
        XCTAssertEqual(CoinFlight(earned: 300, walletBefore: 0, start: 0).coinCount, 8)
        XCTAssertEqual(CoinFlight(earned: 3, walletBefore: 0, start: 0).coinCount, 3)
        XCTAssertEqual(CoinFlight(earned: 0, walletBefore: 0, start: 0).coinCount, 0)
    }

    func test_wallet_startsAtTheOldBalance_andEndsExactlyOnTheNewOne() {
        let flight = CoinFlight(earned: 301, walletBefore: 1_000, start: 2)

        XCTAssertEqual(flight.displayedWallet(at: 0), 1_000)
        XCTAssertEqual(flight.displayedWallet(at: flight.endTime), 1_301)
    }

    func test_wallet_risesAsEachCoinLands_neverDown() {
        let flight = CoinFlight(earned: 250, walletBefore: 40, start: 1)
        var previous = flight.walletBefore

        for step in 0...60 {
            let shown = flight.displayedWallet(at: 1 + Double(step) * 0.03)
            XCTAssertGreaterThanOrEqual(shown, previous)
            previous = shown
        }
        XCTAssertEqual(previous, 290)
    }

    func test_eachCoin_isOnlyInTheAir_betweenLaunchAndLanding() {
        let flight = CoinFlight(earned: 5, walletBefore: 0, start: 1)

        XCTAssertNil(flight.progress(of: 2, at: flight.launchTime(2) - 0.01))
        XCTAssertEqual(flight.progress(of: 2, at: flight.launchTime(2))!, 0, accuracy: 1e-9)
        XCTAssertNil(flight.progress(of: 2, at: flight.landingTime(2)))
        XCTAssertEqual(flight.landed(at: flight.landingTime(2)), 3)
    }

    func test_coinsLaunchInTurn() {
        let flight = CoinFlight(earned: 8, walletBefore: 0, start: 0)

        XCTAssertLessThan(flight.launchTime(0), flight.launchTime(1))
        XCTAssertEqual(flight.endTime, flight.landingTime(7))
    }

    func test_nothingEarned_meansNothingFlies() {
        let flight = CoinFlight(earned: 0, walletBefore: 75, start: 3)

        XCTAssertEqual(flight.endTime, 3)
        XCTAssertEqual(flight.displayedWallet(at: 99), 75)
    }

    func test_hopPath_startsAndEndsOnTheIcons_andArcsUpInBetween() {
        let from = CGPoint(x: 0, y: 0)
        let to = CGPoint(x: 10, y: 40)

        XCTAssertEqual(CoinFlight.point(progress: 0, from: from, to: to, arc: 20), from)
        XCTAssertEqual(CoinFlight.point(progress: 1, from: from, to: to, arc: 20), to)
        let middle = CoinFlight.point(progress: 0.5, from: from, to: to, arc: 20)
        XCTAssertLessThan(middle.y, 40 * 0.75, "the coin lifts above a straight line")
    }
}

@MainActor
final class ResultsCoinTests: XCTestCase {

    private func summary(score: Int, previousBest: Int = 0, golden: Int = 0) -> RoundSummary {
        var stats = RoundStats()
        stats.goldenHits = golden
        return RoundSummary(finalScore: score, previousBest: previousBest, stats: stats, endReason: .timeUp)
    }

    func test_coinsFly_afterTheStarsAndRibbon() {
        let viewModel = ResultsViewModel(summary: summary(score: 24_000, previousBest: 1_000), walletBefore: 50)

        XCTAssertGreaterThan(viewModel.coinFlight.start, viewModel.timeline.ribbonTime)
        XCTAssertGreaterThanOrEqual(viewModel.totalDuration, viewModel.coinFlight.endTime)
    }

    func test_walletText_countsUpToTheNewBalance() {
        let viewModel = ResultsViewModel(summary: summary(score: 12_000, golden: 1), walletBefore: 1_000)

        XCTAssertEqual(viewModel.walletText(at: 0), "1,000")
        XCTAssertEqual(viewModel.walletText(at: viewModel.totalDuration), "1,125")
    }

    func test_skip_landsEveryCoin() {
        let opened = Date(timeIntervalSinceReferenceDate: 0)
        let viewModel = ResultsViewModel(summary: summary(score: 9_000), walletBefore: 0, openedAt: opened)
        let now = opened.addingTimeInterval(0.5)

        viewModel.skip(now: now)

        XCTAssertEqual(viewModel.coinFlight.landed(at: viewModel.elapsed(at: now)), viewModel.coinFlight.coinCount)
    }

    func test_game_showsTheWalletAsItWas_beforeThisRound() {
        let wallet = Wallet(coins: 300)
        let viewModel = GameViewModel(
            scoreViewModel: ScoreViewModel(),
            audioManager: makeSilentAudioManager(),
            configuration: GameEngine.Configuration(spawnInterval: 1_000, perfectWindow: 0, roundDuration: 1, accuracyBonusPerPercent: 0),
            loop: GameLoop(clock: ManualFrameClock()),
            wallet: wallet
        )
        viewModel.start()

        viewModel.advance(by: 2)

        XCTAssertEqual(viewModel.results?.coinFlight.walletBefore, 300)
    }

    func test_coinClink_isAQuickPitchVariedBlip() {
        XCTAssertTrue(SoundCue.coinClink.variesPitch)
        XCTAssertFalse(SoundBank.notes(for: .coinClink).isEmpty)
    }
}

@MainActor
final class RouterCoinTests: XCTestCase {

    func test_finishedRound_depositsCoins_andSavesThem() async throws {
        let (store, directory) = makeTemporaryProfileStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        await store.update { $0.coins = 40 }
        let router = AppRouter(
            loadingViewModel: LoadingViewModel(duration: 0.05, tickInterval: 0.01),
            audioManager: makeSilentAudioManager(),
            scoreViewModel: ScoreViewModel(),
            profileStore: store,
            makeGameViewModel: { _, scoreViewModel, audioManager, settings, wallet in
                GameViewModel(
                    scoreViewModel: scoreViewModel,
                    audioManager: audioManager,
                    configuration: GameEngine.Configuration(spawnInterval: 1_000, perfectWindow: 0, roundDuration: 1, accuracyBonusPerPercent: 0),
                    loop: GameLoop(clock: ManualFrameClock()),
                    settings: settings,
                    wallet: wallet
                )
            }
        )
        await router.runLaunchSequence()
        XCTAssertEqual(router.menuViewModel?.coins, 40)
        router.startGame()
        let game = try XCTUnwrap(router.gameViewModel)
        let spot = GridPosition(column: 1, row: 1)
        game.spawnMole(at: spot, variant: .golden)
        game.handleTap(at: spot)

        game.advance(by: 2)

        let earned = try XCTUnwrap(game.results?.summary.coinsEarned)
        XCTAssertGreaterThan(earned, 0)
        XCTAssertEqual(router.wallet.coins, 40 + earned, "the menu sees the new balance straight away")
        for _ in 0..<50 where await store.load().coins == 40 {
            try await Task.sleep(for: .milliseconds(10))
        }
        let saved = await store.load().coins
        XCTAssertEqual(saved, 40 + earned)
        game.stop()
    }

    func test_resetProgress_emptiesTheWallet() async {
        let (store, directory) = makeTemporaryProfileStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        await store.update { $0.coins = 900 }
        let router = AppRouter(audioManager: makeSilentAudioManager(), scoreViewModel: ScoreViewModel(), profileStore: store)
        await router.runLaunchSequence()

        router.resetProgress()

        XCTAssertEqual(router.wallet.coins, 0)
    }
}

final class ProfileCoinTests: XCTestCase {

    func test_recordRound_addsTheRoundsCoins() {
        var profile = Profile()
        profile.coins = 10
        var stats = RoundStats()
        stats.goldenHits = 2
        let summary = RoundSummary(finalScore: 5_000, previousBest: 0, stats: stats, endReason: .timeUp)

        profile.recordRound(summary, mode: .classic)

        XCTAssertEqual(profile.coins, 10 + summary.coinsEarned)
        XCTAssertEqual(summary.coinsEarned, 50 + 10)
    }
}
