import XCTest
@testable import whack_a_mole

final class IceMoleVariantTests: XCTestCase {

    func test_iceMole_followsTheDesignBible() {
        XCTAssertEqual(MoleVariant.ice.kind, .iceMole)
        XCTAssertEqual(MoleVariant.ice.basePoints, 150)
        XCTAssertEqual(MoleVariant.ice.visibleDuration(standard: 1.4), 1.0)
        XCTAssertEqual(MoleVariant.ice.hitsToDefeat, 1)
        XCTAssertFalse(MoleVariant.ice.breaksComboOnEscape)
    }

    func test_onlyTheIceMole_freezesTheClock() {
        XCTAssertEqual(MoleVariant.ice.freezesRoundClock, 3)
        for variant in MoleVariant.allCases where variant != .ice {
            XCTAssertEqual(variant.freezesRoundClock, 0)
        }
    }
}

final class IceMoleEngineTests: XCTestCase {

    private let spot = GridPosition(column: 1, row: 1)

    private func makeEngine(roundDuration: TimeInterval? = 60, iceMoleProbability: Double = 0) -> GameEngine {
        var configuration = GameEngine.Configuration()
        configuration.perfectWindow = 0
        configuration.roundDuration = roundDuration
        configuration.bombProbability = 0
        configuration.goldenMoleProbability = 0
        configuration.iceMoleProbability = iceMoleProbability
        var engine = GameEngine(configuration: configuration, generator: SeededGenerator(seed: 9))
        engine.start()
        return engine
    }

    func test_hittingAnIceMole_freezesTheClockForThreeSeconds() {
        var engine = makeEngine()
        engine.spawnMole(at: spot, variant: .ice)

        _ = engine.tap(at: spot)

        XCTAssertEqual(engine.roundFreezeRemaining, 3)
        XCTAssertEqual(engine.score.points, 150)
    }

    func test_frozenClock_standsStill_thenResumes() {
        var engine = makeEngine()
        engine.spawnMole(at: spot, variant: .ice)
        _ = engine.tap(at: spot)
        _ = engine.advance(by: GameConstants.hitStopOnHit)

        _ = engine.advance(by: 2.5)
        XCTAssertEqual(engine.roundTimeRemaining ?? -1, 60, accuracy: 1e-9)

        _ = engine.advance(by: 1.5)
        XCTAssertEqual(engine.roundTimeRemaining ?? -1, 59, accuracy: 1e-9)
        XCTAssertEqual(engine.roundFreezeRemaining, 0)
    }

    func test_freezes_stack() {
        var engine = makeEngine()
        engine.spawnMole(at: spot, variant: .ice)
        _ = engine.tap(at: spot)
        engine.spawnMole(at: GridPosition(column: 0, row: 0), variant: .ice)

        _ = engine.tap(at: GridPosition(column: 0, row: 0))

        XCTAssertEqual(engine.roundFreezeRemaining, 6)
    }

    func test_difficultyKeepsProgressing_whileTheClockIsFrozen() {
        var engine = makeEngine(roundDuration: 1_000)
        engine.spawnMole(at: spot, variant: .ice)
        _ = engine.tap(at: spot)
        _ = engine.advance(by: GameConstants.hitStopOnHit)
        let elapsedBefore = engine.elapsedTime

        _ = engine.advance(by: 2)

        XCTAssertEqual(engine.elapsedTime - elapsedBefore, 2, accuracy: 1e-9)
    }

    func test_iceMole_inAnUntimedRound_scoresButFreezesNothing() {
        var engine = makeEngine(roundDuration: nil)
        engine.spawnMole(at: spot, variant: .ice)

        _ = engine.tap(at: spot)

        XCTAssertEqual(engine.roundFreezeRemaining, 0)
        XCTAssertEqual(engine.score.points, 150)
    }

    func test_iceMoles_neverSpawn_inAnUntimedRound() {
        var engine = makeEngine(roundDuration: nil, iceMoleProbability: 1)

        let events = engine.advance(by: 30)

        XCTAssertFalse(events.contains { if case .spawned(_, .iceMole, _) = $0 { true } else { false } })
    }

    func test_iceMoles_spawn_inATimedRound() {
        var engine = makeEngine(roundDuration: 1_000, iceMoleProbability: 1)

        let events = engine.advance(by: 10)

        XCTAssertTrue(events.contains { if case .spawned(_, .iceMole, _) = $0 { true } else { false } })
    }

    func test_restart_clearsAnyFreeze() {
        var engine = makeEngine()
        engine.spawnMole(at: spot, variant: .ice)
        _ = engine.tap(at: spot)
        engine.stop()

        engine.start()

        XCTAssertEqual(engine.roundFreezeRemaining, 0)
    }
}

@MainActor
final class IceMoleViewModelTests: XCTestCase {

    func test_iceMole_hasIceCoat_snowCap_andFrostBreathUntilHit() {
        var mole = MoleModel(position: GridPosition(column: 0, row: 0), variant: .ice)
        let viewModel = MoleViewModel(mole: mole)

        XCTAssertEqual(viewModel.coat, .ice)
        XCTAssertEqual(viewModel.headgear, .snowCap)
        XCTAssertTrue(viewModel.hasFrostBreath)
        XCTAssertFalse(viewModel.hasSparkles)

        mole.isHit = true
        XCTAssertFalse(MoleViewModel(mole: mole).hasFrostBreath)
    }
}

final class FrozenTimerDisplayTests: XCTestCase {

    func test_frozen_whileFreezeRemains() {
        XCTAssertTrue(RoundTimerDisplay(timeRemaining: 30, elapsed: 30, freezeRemaining: 1).isFrozen)
        XCTAssertFalse(RoundTimerDisplay(timeRemaining: 30, elapsed: 30, freezeRemaining: 0).isFrozen)
    }

    func test_untimedRound_isNeverFrozen() {
        XCTAssertFalse(RoundTimerDisplay(timeRemaining: nil, elapsed: 30, freezeRemaining: 3).isFrozen)
    }

    func test_frozenClock_doesNotPanic_evenInTheFinalSeconds() {
        let display = RoundTimerDisplay(timeRemaining: 5, elapsed: 55, freezeRemaining: 2)

        XCTAssertFalse(display.isUrgent)
        XCTAssertEqual(display.pulse, 0)
    }
}

final class FrostEffectTests: XCTestCase {

    func test_iceHit_throwsFrost() {
        let hit = GameEvent.hit(id: UUID(), kind: .iceMole, position: GridPosition(column: 2, row: 0), points: 150)

        XCTAssertEqual(BoardEffect.burst(for: hit)?.0, .frost)
    }

    func test_frostBurst_isMostlySnowflakes_thatFallGently() {
        var system = ParticleSystem(seed: 5)

        system.emit(.frost, at: .zero, time: 0)

        let flakes = system.particles.filter { $0.kind == .snowflake }
        XCTAssertGreaterThan(flakes.count, system.particles.count / 2)
        XCTAssertLessThan(ParticleSystem.gravity(for: .snowflake), ParticleSystem.gravity(for: .star))
        XCTAssertGreaterThan(ParticleSystem.gravity(for: .snowflake), 0)
    }

    func test_frostBreath_puffsDriftAwayFromTheMouth_andStayInFrame() {
        for time in stride(from: 0.0, to: 3.0, by: 0.13) {
            for puff in FrostBreath.puffs(at: time) {
                XCTAssertLessThanOrEqual(puff.x, FrostBreath.mouth.x + 1e-9)
                XCTAssertTrue((0...1).contains(puff.x))
                XCTAssertTrue((0...1).contains(puff.y))
                XCTAssertTrue((0...1).contains(puff.opacity))
            }
        }
    }
}
