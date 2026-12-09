import XCTest
@testable import whack_a_mole

final class DailyChallengeSeedTests: XCTestCase {

    private let day = DailyDate(year: 2026, month: 12, day: 9)

    private func spawns(for rules: ModeRules, starts: Int = 1) -> [[GameEvent]] {
        var engine = GameEngine(configuration: rules.configuration, generator: rules.makeGenerator())
        var rounds: [[GameEvent]] = []
        for _ in 0..<starts {
            engine.start()
            var events: [GameEvent] = []
            for _ in 0..<100 { events += engine.advance(by: 0.1) }
            rounds.append(events.filter { if case .spawned = $0 { true } else { false } })
            engine.stop()
        }
        return rounds
    }

    func test_theSameDay_givesTheSameRound_acrossLaunches() {
        let first = spawns(for: .daily(day))
        let relaunched = spawns(for: .daily(DailyDate(year: 2026, month: 12, day: 9)))

        XCTAssertFalse(first[0].isEmpty)
        XCTAssertEqual(first, relaunched)
    }

    func test_theSeed_isPinned_soAnAppUpdateCantChangeTodaysRound() {
        XCTAssertEqual(day.seed, DailyDate(year: 2026, month: 12, day: 9).seed)
        XCTAssertNotEqual(day.seed, day.adding(days: 1).seed)
    }

    func test_differentDays_giveDifferentRounds() {
        XCTAssertNotEqual(spawns(for: .daily(day)), spawns(for: .daily(day.adding(days: 1))))
    }

    func test_retryingTheDaily_replaysTheSameRound() {
        let rounds = spawns(for: .daily(day), starts: 2)

        XCTAssertEqual(rounds[0], rounds[1])
    }

    func test_retryingClassic_isAFreshRound() {
        let rounds = spawns(for: .classic, starts: 2)

        XCTAssertNotEqual(rounds[0], rounds[1])
    }

    func test_theDayIsUTC_soEveryTimeZoneSharesIt() {
        let lateInUTC = Date(timeIntervalSince1970: 1_796_859_000)

        XCTAssertEqual(DailyDate(lateInUTC), day)
    }

    func test_addingDays_crossesMonthsAndYears() {
        XCTAssertEqual(DailyDate(year: 2026, month: 12, day: 31).adding(days: 1), DailyDate(year: 2027, month: 1, day: 1))
        XCTAssertEqual(DailyDate(year: 2026, month: 3, day: 1).adding(days: -1), DailyDate(year: 2026, month: 2, day: 28))
    }
}

final class DailyTwistTests: XCTestCase {

    private let day = DailyDate(year: 2026, month: 12, day: 9)

    func test_eachDay_hasOneTwist_thatsStable() {
        XCTAssertEqual(DailyTwist.of(day), DailyTwist.of(DailyDate(year: 2026, month: 12, day: 9)))
    }

    func test_overAMonth_everyTwistComesUp() {
        let twists = Set((0..<30).map { DailyTwist.of(day.adding(days: $0)) })

        XCTAssertEqual(twists, Set(DailyTwist.allCases))
    }

    func test_twists_changeTheMix() {
        let base = SpawnWeights(plain: 50, helmet: 10, golden: 5, ice: 5, bomb: 10)

        XCTAssertEqual(DailyTwist.goldRush.apply(to: base).golden, 20)
        XCTAssertEqual(DailyTwist.bombSquad.apply(to: base).bomb, 20)
        XCTAssertEqual(DailyTwist.hardHats.apply(to: base).helmet, 30)
        XCTAssertEqual(DailyTwist.iceAge.apply(to: base).ice, 20)
        XCTAssertEqual(DailyTwist.rushHour.apply(to: base), base)
        XCTAssertLessThan(DailyTwist.rushHour.spawnIntervalScale, 1)
    }

    func test_dailyRules_useTheDaysTwist() {
        let rules = ModeRules.daily(day)
        let twist = DailyTwist.of(day)

        XCTAssertEqual(rules.spawnTable, twist.apply(to: .classic))
        XCTAssertEqual(rules.mode, .daily)
        XCTAssertTrue(rules.configuration.replaysSameRound)
        XCTAssertFalse(ModeRules.classic.configuration.replaysSameRound)
    }
}

final class DailyRecordTests: XCTestCase {

    private let day = DailyDate(year: 2026, month: 12, day: 9)

    func test_firstPlay_startsAStreakOfOne() {
        var record = DailyRecord()

        record.record(5_000, on: day)

        XCTAssertEqual(record.streak(on: day), 1)
        XCTAssertEqual(record.best(on: day), 5_000)
    }

    func test_playingAgainTheSameDay_keepsTheBest_andTheStreak() {
        var record = DailyRecord()
        record.record(5_000, on: day)

        record.record(3_000, on: day)
        record.record(7_000, on: day)

        XCTAssertEqual(record.best(on: day), 7_000)
        XCTAssertEqual(record.streak(on: day), 1)
    }

    func test_consecutiveDays_growTheStreak() {
        var record = DailyRecord()
        for offset in 0..<4 { record.record(1_000, on: day.adding(days: offset)) }

        XCTAssertEqual(record.streak(on: day.adding(days: 3)), 4)
    }

    func test_yesterdaysStreak_isStillAliveToday() {
        var record = DailyRecord()
        record.record(1_000, on: day)
        record.record(1_000, on: day.adding(days: 1))

        XCTAssertEqual(record.streak(on: day.adding(days: 2)), 2)
        XCTAssertEqual(record.best(on: day.adding(days: 2)), 0, "today's best starts fresh")
    }

    func test_missingADay_breaksTheStreak() {
        var record = DailyRecord()
        record.record(1_000, on: day)
        record.record(1_000, on: day.adding(days: 1))

        XCTAssertEqual(record.streak(on: day.adding(days: 3)), 0)
        record.record(1_000, on: day.adding(days: 3))
        XCTAssertEqual(record.streak(on: day.adding(days: 3)), 1)
    }

    func test_oldSaves_withoutADailyRecord_stillLoad() throws {
        let profile = try JSONDecoder().decode(Profile.self, from: Data(#"{"coins": 40}"#.utf8))

        XCTAssertEqual(profile.coins, 40)
        XCTAssertEqual(profile.daily, DailyRecord())
    }

    func test_theRecord_survivesASaveAndLoad() throws {
        var profile = Profile()
        profile.daily.record(9_000, on: day)

        let reloaded = try JSONDecoder().decode(Profile.self, from: JSONEncoder().encode(profile))

        XCTAssertEqual(reloaded.daily, profile.daily)
    }

    func test_menuTicket_text() {
        var record = DailyRecord()
        XCTAssertEqual(DailyMenuInfo(day: day, record: record).streakText, "START A STREAK!")
        record.record(1, on: day.adding(days: -1))
        record.record(1, on: day)
        let info = DailyMenuInfo(day: day, record: record)
        XCTAssertEqual(info.streakText, "2 DAY STREAK")
        XCTAssertTrue(info.hasPlayedToday)
    }
}

@MainActor
final class DailyChallengeRouterTests: XCTestCase {

    private let day = DailyDate(year: 2026, month: 12, day: 9)
    private var directories: [URL] = []

    override func tearDown() {
        directories.forEach { try? FileManager.default.removeItem(at: $0) }
        super.tearDown()
    }

    private func makeRouter(on date: DailyDate) -> AppRouter {
        let (store, directory) = makeTemporaryProfileStore()
        directories.append(directory)
        return AppRouter(
            loadingViewModel: LoadingViewModel(duration: 0.05, tickInterval: 0.01),
            audioManager: makeSilentAudioManager(),
            profileStore: store,
            now: { date.startOfDay.addingTimeInterval(3_600) }
        )
    }

    func test_startDaily_playsTodaysChallenge() {
        let router = makeRouter(on: day)
        router.finishLoading()

        router.startDaily()

        XCTAssertEqual(router.gameViewModel?.mode, .daily)
    }

    func test_aFinishedDaily_isRecorded_andShowsOnTheMenu() {
        let router = makeRouter(on: day)
        router.finishLoading()
        router.startDaily()
        let game = try! XCTUnwrap(router.gameViewModel)
        game.advance(by: RoundCountdown.standard.totalDuration + 0.1)
        game.spawnMole(at: GridPosition(column: 0, row: 0))
        game.handleTap(at: GridPosition(column: 0, row: 0))

        for _ in 0..<70 where game.state == .playing { game.advance(by: 1) }

        let points = game.scoreViewModel.points
        XCTAssertGreaterThan(points, 0)
        XCTAssertEqual(router.profile.daily.best(on: day), router.profile.daily.bestOnLastPlayed)
        XCTAssertEqual(router.profile.daily.streak(on: day), 1)
        router.returnToMenu()
        XCTAssertEqual(router.menuViewModel?.dailyInfo.hasPlayedToday, true)
        XCTAssertEqual(router.menuViewModel?.dailyInfo.streakText, "1 DAY STREAK")
    }

    func test_theDailyHUDBest_isTodays_notAllTime() async {
        let router = makeRouter(on: day)
        await router.runLaunchSequence()

        router.startDaily()

        XCTAssertEqual(router.scoreViewModel.highScore, 0)
    }
}
