import XCTest
@testable import whack_a_mole

final class ModeRulesTests: XCTestCase {

    func test_classic_isTheStandardSixtySecondRound() {
        let configuration = ModeRules.classic.configuration

        XCTAssertEqual(configuration.roundDuration, 60)
        XCTAssertEqual(configuration.startingHearts, 3)
        XCTAssertNil(configuration.escapesPerHeart)
        XCTAssertEqual(configuration.spawnTable, .classic)
        XCTAssertEqual(configuration, GameEngine.Configuration.standard, "Classic plays exactly as the game always has")
    }

    func test_endless_isUntimed_speedsUpEvery20s_andPunishesEscapes() {
        let configuration = ModeRules.endless.configuration

        XCTAssertNil(configuration.roundDuration)
        XCTAssertEqual(configuration.levelUpInterval, 20)
        XCTAssertEqual(configuration.escapesPerHeart, 5)
        XCTAssertEqual(configuration.spawnTable, .endless)
    }

    func test_daily_isATimedClassicRound_seededFromTheDate() {
        let rules = ModeRules.daily(DailyDate(year: 2026, month: 12, day: 9))

        XCTAssertEqual(rules.mode, .daily)
        XCTAssertEqual(rules.configuration.roundDuration, 60)
        XCTAssertEqual(rules.seedSource, .day(DailyDate(year: 2026, month: 12, day: 9)))
    }

    func test_rulesForMode_pickTheRightRules() {
        XCTAssertEqual(ModeRules.rules(for: .classic), .classic)
        XCTAssertEqual(ModeRules.rules(for: .endless), .endless)
        XCTAssertEqual(ModeRules.rules(for: .daily).mode, .daily)
    }

    func test_fixedSeed_replaysTheSameRound() {
        var first = SeedSource.fixed(42).makeGenerator()
        var second = SeedSource.fixed(42).makeGenerator()

        XCTAssertEqual((0..<5).map { _ in first.next() }, (0..<5).map { _ in second.next() })
    }
}

final class DailyDateTests: XCTestCase {

    func test_seed_isAPureFunctionOfTheDate() {
        // A hard-coded value: if this changes, every player's Daily for the day changes too.
        let seed = DailyDate(year: 2026, month: 12, day: 9).seed

        XCTAssertEqual(seed, DailyDate(year: 2026, month: 12, day: 9).seed)
        XCTAssertEqual(seed, Self.expectedSeedFor20261209)
    }

    func test_differentDays_getDifferentSeeds() {
        let days = (1...28).map { DailyDate(year: 2027, month: 2, day: $0).seed }

        XCTAssertEqual(Set(days).count, days.count)
        XCTAssertNotEqual(DailyDate(year: 2026, month: 1, day: 2).seed, DailyDate(year: 2026, month: 2, day: 1).seed)
    }

    func test_day_isTakenInUTC_notTheLocalTimeZone() {
        // 23:30 UTC on 9 Dec is already 10 Dec in Tokyo; everyone still gets the 9th.
        let lateOnTheNinth = Date(timeIntervalSince1970: 1_796_859_000)

        XCTAssertEqual(DailyDate(lateOnTheNinth), DailyDate(year: 2026, month: 12, day: 9))
    }

    func test_twoTimesOnTheSameDay_shareAChallenge() {
        let morning = Date(timeIntervalSince1970: 1_796_774_400 + 60)
        let night = Date(timeIntervalSince1970: 1_796_774_400 + 86_000)

        XCTAssertEqual(DailyDate(morning).seed, DailyDate(night).seed)
    }

    func test_sameDailySeed_spawnsTheSameRound() {
        func firstSpawns() -> [GridPosition] {
            var engine = GameEngine(configuration: ModeRules.daily(DailyDate(year: 2026, month: 12, day: 9)).configuration,
                                    generator: ModeRules.daily(DailyDate(year: 2026, month: 12, day: 9)).makeGenerator())
            engine.start()
            return engine.advance(by: 10).compactMap {
                if case .spawned(_, _, let position) = $0 { position } else { nil }
            }
        }

        XCTAssertFalse(firstSpawns().isEmpty)
        XCTAssertEqual(firstSpawns(), firstSpawns())
    }

    private static let expectedSeedFor20261209: UInt64 = {
        var mixer = SeededGenerator(seed: UInt64(20_261_209) ^ 0xDA11_C4A1_1E46_E5ED)
        return mixer.next()
    }()
}

final class EscapePenaltyTests: XCTestCase {

    private let spot = GridPosition(column: 0, row: 0)

    private func makeEngine(escapesPerHeart: Int?) -> GameEngine {
        var configuration = GameEngine.Configuration(spawnInterval: 1_000, roundDuration: nil)
        configuration.escapesPerHeart = escapesPerHeart
        var engine = GameEngine(configuration: configuration, generator: SeededGenerator(seed: 1))
        engine.start()
        return engine
    }

    private func letAMoleEscape(_ engine: inout GameEngine, variant: MoleVariant = .plain) -> [GameEvent] {
        engine.spawnMole(at: spot, variant: variant)
        return engine.advance(by: 5)
    }

    func test_everyFifthEscape_costsAHeart() {
        var engine = makeEngine(escapesPerHeart: 5)

        for _ in 0..<4 { _ = letAMoleEscape(&engine) }
        XCTAssertEqual(engine.hearts, 3)

        let events = letAMoleEscape(&engine)

        XCTAssertEqual(engine.hearts, 2)
        XCTAssertTrue(events.contains(.heartLost(remaining: 2)))
    }

    func test_goldenAndIceEscapes_areFree() {
        var engine = makeEngine(escapesPerHeart: 1)

        _ = letAMoleEscape(&engine, variant: .golden)
        _ = letAMoleEscape(&engine, variant: .ice)

        XCTAssertEqual(engine.hearts, 3)
    }

    func test_withoutAPenalty_escapesNeverCostHearts() {
        var engine = makeEngine(escapesPerHeart: nil)

        for _ in 0..<10 { _ = letAMoleEscape(&engine) }

        XCTAssertEqual(engine.hearts, 3)
    }

    func test_runningOutOfHeartsFromEscapes_endsTheRound() {
        var engine = makeEngine(escapesPerHeart: 1)

        _ = letAMoleEscape(&engine)
        _ = letAMoleEscape(&engine)
        let events = letAMoleEscape(&engine)

        XCTAssertEqual(engine.hearts, 0)
        XCTAssertEqual(engine.state, .gameOver)
        XCTAssertEqual(engine.endReason, .outOfHearts)
        XCTAssertTrue(events.contains { if case .roundEnded = $0 { true } else { false } })
    }

    func test_startingHearts_comeFromTheConfiguration() {
        var configuration = GameEngine.Configuration(spawnInterval: 1_000)
        configuration.startingHearts = 5
        var engine = GameEngine(configuration: configuration)

        engine.start()

        XCTAssertEqual(engine.hearts, 5)
    }

    func test_restart_resetsTheEscapeCount() {
        var engine = makeEngine(escapesPerHeart: 2)
        _ = letAMoleEscape(&engine)
        engine.stop()

        engine.start()
        _ = letAMoleEscape(&engine)

        XCTAssertEqual(engine.hearts, 3, "one escape after a restart is not the second of a pair")
    }
}

@MainActor
final class ModeWiringTests: XCTestCase {

    func test_gameViewModel_builtFromRules_keepsItsMode() {
        let viewModel = GameViewModel(rules: .endless, scoreViewModel: ScoreViewModel(), audioManager: makeSilentAudioManager(), countdown: .none)

        XCTAssertEqual(viewModel.mode, .endless)
        XCTAssertNil(viewModel.engine.configuration.roundDuration)
    }

    func test_finishedRound_isRecordedUnderItsMode() async throws {
        let (store, directory) = makeTemporaryProfileStore()
        defer { try? FileManager.default.removeItem(at: directory) }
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
                    wallet: wallet,
                    mode: .daily
                )
            }
        )
        await router.runLaunchSequence()
        router.startGame()
        let game = try XCTUnwrap(router.gameViewModel)
        let spot = GridPosition(column: 1, row: 1)
        game.spawnMole(at: spot)
        game.handleTap(at: spot)

        game.advance(by: 2)

        for _ in 0..<50 where await store.load().best(for: .daily) == 0 {
            try await Task.sleep(for: .milliseconds(10))
        }
        let best = await store.load().best(for: .daily)
        XCTAssertGreaterThan(best, 0)
        game.stop()
    }
}
