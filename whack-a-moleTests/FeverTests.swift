import XCTest
@testable import whack_a_mole

final class FeverEngineTests: XCTestCase {

    private let spot = GridPosition(column: 1, row: 1)

    private func makeEngine() -> GameEngine {
        var configuration = GameEngine.Configuration()
        configuration.perfectWindow = 0
        configuration.roundDuration = nil
        configuration.bombProbability = 0
        configuration.goldenMoleProbability = 0
        configuration.iceMoleProbability = 0
        configuration.spawnInterval = 1_000
        var engine = GameEngine(configuration: configuration, generator: SeededGenerator(seed: 3))
        engine.start()
        return engine
    }

    @discardableResult
    private func hit(_ engine: inout GameEngine, times: Int) -> [GameEvent] {
        var events: [GameEvent] = []
        for _ in 0..<times {
            engine.spawnMole(at: spot)
            events += engine.tap(at: spot)
            events += engine.advance(by: GameConstants.hitStopOnHit + GameEngine.Configuration().moleHitDisplayDuration + 0.01)
        }
        return events
    }

    func test_noFever_beforeTheFifteenthHit() {
        var engine = makeEngine()

        let events = hit(&engine, times: 14)

        XCTAssertFalse(engine.isFeverActive)
        XCTAssertFalse(events.contains(.feverStarted(duration: 8)))
    }

    func test_fifteenthHitInARow_startsAnEightSecondFever() {
        var engine = makeEngine()
        hit(&engine, times: 14)
        engine.spawnMole(at: spot)

        let events = engine.tap(at: spot)

        XCTAssertTrue(engine.isFeverActive)
        XCTAssertEqual(engine.feverRemaining, GameConstants.feverDuration)
        XCTAssertTrue(events.contains(.feverStarted(duration: GameConstants.feverDuration)))
    }

    func test_feverDoublesPoints_onTopOfTheMultiplier() {
        var engine = makeEngine()
        hit(&engine, times: 15)
        let before = engine.score.points
        engine.spawnMole(at: spot)

        _ = engine.tap(at: spot)

        let tier = ScoreMultiplier.tier(forCombo: 16)
        XCTAssertEqual(engine.score.points - before, GameConstants.basePointsPerHit * tier * 2)
    }

    func test_fifteenthHit_itselfIsNotDoubled() {
        var engine = makeEngine()
        hit(&engine, times: 14)
        let before = engine.score.points
        engine.spawnMole(at: spot)

        _ = engine.tap(at: spot)

        XCTAssertEqual(engine.score.points - before, GameConstants.basePointsPerHit * ScoreMultiplier.tier(forCombo: 15))
    }

    func test_feverRunsOut_afterEightSeconds() {
        var engine = makeEngine()
        hit(&engine, times: 15)
        let remaining = engine.feverRemaining

        let early = engine.advance(by: remaining - 0.1)
        XCTAssertTrue(engine.isFeverActive)
        XCTAssertFalse(early.contains(.feverEnded))

        let late = engine.advance(by: 0.2)
        XCTAssertFalse(engine.isFeverActive)
        XCTAssertEqual(late.filter { $0 == .feverEnded }.count, 1)
    }

    func test_comboBreak_endsFeverEarly() {
        var engine = makeEngine()
        hit(&engine, times: 15)

        let events = engine.tap(at: GridPosition(column: 0, row: 0))

        XCTAssertFalse(engine.isFeverActive)
        XCTAssertTrue(events.contains(.feverEnded))
    }

    func test_thirtiethHit_topsFeverBackUp() {
        var engine = makeEngine()
        hit(&engine, times: 29)
        XCTAssertLessThan(engine.feverRemaining, GameConstants.feverDuration)
        engine.spawnMole(at: spot)

        let events = engine.tap(at: spot)

        XCTAssertEqual(engine.feverRemaining, GameConstants.feverDuration)
        XCTAssertTrue(events.contains(.feverStarted(duration: GameConstants.feverDuration)))
    }

    func test_restart_endsFever() {
        var engine = makeEngine()
        hit(&engine, times: 15)
        engine.stop()

        engine.start()

        XCTAssertFalse(engine.isFeverActive)
    }

    func test_feverEvents_haveNoBoardPosition() {
        XCTAssertNil(GameEvent.feverStarted(duration: 8).position)
        XCTAssertNil(GameEvent.feverEnded.position)
    }
}

final class FeverDisplayTests: XCTestCase {

    func test_progress_drainsFromOneToZero() {
        XCTAssertEqual(FeverDisplay(remaining: 8, duration: 8).progress, 1)
        XCTAssertEqual(FeverDisplay(remaining: 2, duration: 8).progress, 0.25)
        XCTAssertEqual(FeverDisplay(remaining: 0, duration: 8).progress, 0)
    }

    func test_active_andEnding() {
        XCTAssertFalse(FeverDisplay.off.isActive)
        XCTAssertTrue(FeverDisplay(remaining: 5, duration: 8).isActive)
        XCTAssertFalse(FeverDisplay(remaining: 5, duration: 8).isEnding)
        XCTAssertTrue(FeverDisplay(remaining: 1.5, duration: 8).isEnding)
        XCTAssertFalse(FeverDisplay.off.isEnding)
    }

    func test_marquee_alternatesWhenCalm_regardlessOfTime() {
        XCTAssertEqual(MarqueeChase.colourIndex(bulb: 0, at: 0, isFever: false), 0)
        XCTAssertEqual(MarqueeChase.colourIndex(bulb: 1, at: 0, isFever: false), 1)
        XCTAssertEqual(MarqueeChase.colourIndex(bulb: 0, at: 3.7, isFever: false), 0)
    }

    func test_marquee_chasesAlongTheBulbs_duringFever() {
        let step = 1 / MarqueeChase.speed
        let now = (0..<6).map { MarqueeChase.colourIndex(bulb: $0, at: 0.01, isFever: true) }
        let next = (0..<6).map { MarqueeChase.colourIndex(bulb: $0, at: 0.01 + step, isFever: true) }

        XCTAssertEqual(Array(now.dropLast()), Array(next.dropFirst()))
        XCTAssertTrue(now.allSatisfy { (0..<MarqueeChase.colourCount).contains($0) })
    }
}

final class FeverHapticsTests: XCTestCase {

    func test_feverStart_isASuccessBuzz() {
        XCTAssertEqual(HapticsDirector.feedback(for: .feverStarted(duration: 8)), [.success])
        XCTAssertEqual(HapticsDirector.feedback(for: .feverEnded), [])
    }
}
