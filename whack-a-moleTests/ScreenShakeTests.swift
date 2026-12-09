import XCTest
@testable import whack_a_mole

final class ScreenShakeTests: XCTestCase {

    func test_newShake_isSettled_withNoOffset() {
        let shake = ScreenShake()

        XCTAssertTrue(shake.isSettled(at: 5))
        XCTAssertEqual(shake.offset(at: 5), .zero)
    }

    func test_add_raisesTrauma() {
        var shake = ScreenShake()

        shake.add(0.5, at: 10)

        XCTAssertEqual(shake.trauma(at: 10), 0.5, accuracy: 1e-9)
    }

    func test_trauma_decaysLinearly_toZero() {
        var shake = ScreenShake()
        shake.add(0.9, at: 10)

        XCTAssertEqual(shake.trauma(at: 10.25), 0.9 - ScreenShake.decayPerSecond * 0.25, accuracy: 1e-9)
        XCTAssertEqual(shake.trauma(at: 20), 0)
        XCTAssertTrue(shake.isSettled(at: 20))
    }

    func test_trauma_isCappedAtOne() {
        var shake = ScreenShake()

        shake.add(0.8, at: 0)
        shake.add(0.8, at: 0)

        XCTAssertEqual(shake.trauma(at: 0), 1)
    }

    func test_add_stacksOnWhatIsLeft_notTheOriginalAmount() {
        var shake = ScreenShake()
        shake.add(0.6, at: 0)

        shake.add(0.2, at: 0.2)

        XCTAssertEqual(shake.trauma(at: 0.2), 0.6 - ScreenShake.decayPerSecond * 0.2 + 0.2, accuracy: 1e-9)
    }

    func test_negativeTrauma_isIgnored() {
        var shake = ScreenShake()
        shake.add(0.5, at: 0)

        shake.add(-1, at: 0)

        XCTAssertEqual(shake.trauma(at: 0), 0.5, accuracy: 1e-9)
    }

    func test_settlesAt_isWhenTraumaReachesZero() {
        var shake = ScreenShake()
        shake.add(0.9, at: 3)

        XCTAssertEqual(shake.settlesAt, 3 + 0.9 / ScreenShake.decayPerSecond, accuracy: 1e-9)
        XCTAssertFalse(shake.isSettled(at: shake.settlesAt - 0.01))
        XCTAssertTrue(shake.isSettled(at: shake.settlesAt + 0.001))
    }

    func test_offset_isBoundedByTraumaSquared() {
        var shake = ScreenShake()
        shake.add(0.5, at: 0)

        for step in 0..<50 {
            let time = Double(step) * 0.005
            let limit = pow(shake.trauma(at: time), 2)
            let offset = shake.offset(at: time)
            XCTAssertLessThanOrEqual(abs(offset.x), ScreenShake.maxTranslation * CGFloat(limit) + 1e-9)
            XCTAssertLessThanOrEqual(abs(offset.y), ScreenShake.maxTranslation * CGFloat(limit) + 1e-9)
            XCTAssertLessThanOrEqual(abs(offset.rotation), ScreenShake.maxRotationDegrees * limit + 1e-9)
        }
    }

    func test_fullTrauma_movesTheScreenNoticeably() {
        var shake = ScreenShake()
        shake.add(1, at: 0)

        let largest = (0..<20).map { abs(shake.offset(at: Double($0) * 0.01).x) }.max() ?? 0

        XCTAssertGreaterThan(largest, ScreenShake.maxTranslation * 0.3)
    }

    func test_noise_staysWithinUnitRange() {
        for step in 0..<500 {
            let value = ScreenShake.noise(Double(step) * 0.013, frequency: 27, phase: 1)
            XCTAssertLessThanOrEqual(abs(value), 1)
        }
    }

    func test_onlyBombs_shakeTheScreen() {
        let spot = GridPosition(column: 0, row: 0)

        XCTAssertEqual(ShakeTrauma.amount(for: .bombHit(id: UUID(), position: spot)), ShakeTrauma.bomb)
        XCTAssertEqual(ShakeTrauma.amount(for: .hit(id: UUID(), kind: .mole, position: spot, points: 100)), 0)
        XCTAssertEqual(ShakeTrauma.amount(for: .emptyTap(position: spot)), 0)
    }
}

@MainActor
final class EffectsViewModelTests: XCTestCase {

    func test_bombHit_addsTrauma_atTheCurrentTime() {
        let viewModel = EffectsViewModel(now: { 100 })

        viewModel.handle([.bombHit(id: UUID(), position: GridPosition(column: 1, row: 1))])

        XCTAssertEqual(viewModel.shake.trauma(at: 100), ShakeTrauma.bomb, accuracy: 1e-9)
    }

    func test_ordinaryEvents_leaveTheScreenStill() {
        let viewModel = EffectsViewModel(now: { 100 })

        viewModel.handle([.emptyTap(position: GridPosition(column: 1, row: 1)), .levelUp(level: 2)])

        XCTAssertTrue(viewModel.shake.isSettled(at: 100))
    }

    func test_addTrauma_isAvailableForHeavyHits() {
        let viewModel = EffectsViewModel(now: { 7 })

        viewModel.addTrauma(ShakeTrauma.heavyHit)

        XCTAssertEqual(viewModel.shake.trauma(at: 7), ShakeTrauma.heavyHit, accuracy: 1e-9)
    }

    func test_reset_stopsTheShake() {
        let viewModel = EffectsViewModel(now: { 7 })
        viewModel.addTrauma(1)

        viewModel.reset()

        XCTAssertTrue(viewModel.shake.isSettled(at: 7))
    }

    func test_gameViewModel_shakesOnBombHit() {
        let effects = EffectsViewModel(now: { 50 })
        let viewModel = GameViewModel(
            scoreViewModel: ScoreViewModel(userDefaults: makeIsolatedUserDefaults()),
            audioManager: makeSilentAudioManager(),
            loop: GameLoop(clock: ManualFrameClock()),
            effects: effects
        )
        viewModel.start()
        let spot = GridPosition(column: 1, row: 1)
        viewModel.spawnBomb(at: spot)
        viewModel.advance(by: GameConstants.bombRiseDuration + 0.01)

        viewModel.handleTap(at: spot)

        XCTAssertGreaterThan(effects.shake.trauma(at: 50), 0)
    }
}
