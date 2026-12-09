import XCTest
@testable import whack_a_mole

@MainActor
final class AutoplayBotTests: XCTestCase {

    private let position = GridPosition(column: 1, row: 2)

    private func makeBot(missChance: Double = 0, seed: UInt64 = 1) -> AutoplayBot {
        var skill = AutoplayBot.Skill.human
        skill.missChance = missChance
        return AutoplayBot(skill: skill, generator: SeededGenerator(seed: seed))
    }

    func test_observe_moleSpawn_plansTapWithinReactionRange() {
        var bot = makeBot()
        let id = UUID()

        bot.observe([.spawned(id: id, kind: .mole, position: position)], at: 10)

        XCTAssertEqual(bot.plannedTaps.count, 1)
        let tap = bot.plannedTaps[0]
        XCTAssertEqual(tap.occupantID, id)
        XCTAssertEqual(tap.position, position)
        XCTAssertTrue((10.15...10.4).contains(tap.time))
    }

    func test_observe_bombSpawn_isNeverTargeted() {
        var bot = makeBot()

        bot.observe([.spawned(id: UUID(), kind: .bomb, position: position)], at: 0)

        XCTAssertTrue(bot.plannedTaps.isEmpty)
    }

    func test_observe_withCertainMiss_plansNothing() {
        var bot = makeBot(missChance: 1)

        bot.observe([.spawned(id: UUID(), kind: .mole, position: position)], at: 0)

        XCTAssertTrue(bot.plannedTaps.isEmpty)
    }

    func test_observe_crack_plansFollowUpTap() {
        var bot = makeBot()
        let id = UUID()

        bot.observe([.cracked(id: id, position: position)], at: 2)

        XCTAssertEqual(bot.plannedTaps, [.init(occupantID: id, position: position, time: 2 + AutoplayBot.Skill.human.followUpDelay)])
    }

    func test_observe_escape_cancelsPlannedTap() {
        var bot = makeBot()
        let id = UUID()
        bot.observe([.spawned(id: id, kind: .mole, position: position)], at: 0)

        bot.observe([.escaped(id: id, kind: .mole, position: position)], at: 0.1)

        XCTAssertTrue(bot.plannedTaps.isEmpty)
    }

    func test_observe_roundEnded_cancelsEverything() {
        var bot = makeBot()
        bot.observe([.spawned(id: UUID(), kind: .mole, position: position)], at: 0)

        bot.observe([.roundEnded(finalScore: 0)], at: 0.1)

        XCTAssertTrue(bot.plannedTaps.isEmpty)
    }

    func test_dueTaps_returnsOnlyDueTaps_andRemovesThem() {
        var bot = makeBot()
        bot.observe([.cracked(id: UUID(), position: position)], at: 0)

        XCTAssertTrue(bot.dueTaps(at: 0.05).isEmpty)
        XCTAssertEqual(bot.dueTaps(at: 1).count, 1)
        XCTAssertTrue(bot.plannedTaps.isEmpty)
    }

    func test_sameSeed_producesSamePlan() {
        var first = makeBot(missChance: 0.3, seed: 9)
        var second = makeBot(missChance: 0.3, seed: 9)
        let events = (0..<20).map { column in
            GameEvent.spawned(id: UUID(), kind: .mole, position: GridPosition(column: column % 3, row: 0))
        }

        first.observe(events, at: 0)
        second.observe(events, at: 0)

        XCTAssertEqual(first.plannedTaps, second.plannedTaps)
    }

    func test_autoplayingGame_scoresPoints_andNeverHitsABomb() {
        let viewModel = GameViewModel(
            scoreViewModel: ScoreViewModel(userDefaults: makeIsolatedUserDefaults()),
            audioManager: AudioManager(userDefaults: makeIsolatedUserDefaults()),
            generator: SeededGenerator(seed: 11),
            loop: GameLoop(clock: ManualFrameClock()),
            autoplay: makeBot(missChance: 0.1, seed: 12)
        )
        viewModel.start()

        for _ in 0..<(20 * 60) {
            viewModel.advance(by: 1.0 / 60.0)
        }

        XCTAssertEqual(viewModel.state, .playing)
        XCTAssertGreaterThan(viewModel.scoreViewModel.points, 0)
        viewModel.stop()
    }
}
