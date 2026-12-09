import XCTest
@testable import whack_a_mole

final class MoleIdleMotionTests: XCTestCase {

    func test_blinkGaps_areBetweenTwoAndFourSeconds() {
        let motion = MoleIdleMotion(seed: 7)

        XCTAssertGreaterThanOrEqual(motion.blinkStarts.first ?? 0, 2)
        XCTAssertLessThanOrEqual(motion.blinkStarts.first ?? 0, 4)
        for (earlier, later) in zip(motion.blinkStarts, motion.blinkStarts.dropFirst()) {
            XCTAssertTrue((2...4).contains(later - earlier))
        }
    }

    func test_blinkSchedule_coversTheHorizon() {
        let motion = MoleIdleMotion(seed: 7)

        XCTAssertGreaterThan(motion.blinkStarts.last ?? 0, MoleIdleMotion.scheduleHorizon - 4)
        XCTAssertLessThan(motion.blinkStarts.last ?? .infinity, MoleIdleMotion.scheduleHorizon)
    }

    func test_isBlinking_onlyDuringABlink() {
        let motion = MoleIdleMotion(seed: 7)
        let start = motion.blinkStarts[0]

        XCTAssertFalse(motion.isBlinking(at: start - 0.01))
        XCTAssertTrue(motion.isBlinking(at: start))
        XCTAssertTrue(motion.isBlinking(at: start + MoleIdleMotion.blinkDuration / 2))
        XCTAssertFalse(motion.isBlinking(at: start + MoleIdleMotion.blinkDuration))
    }

    func test_neverBlinks_inTheFirstTwoSeconds() {
        let motion = MoleIdleMotion(seed: 99)

        for tenth in 0..<20 {
            XCTAssertFalse(motion.isBlinking(at: Double(tenth) / 10))
        }
    }

    func test_sameSeed_givesSameMotion_differentSeeds_differ() {
        XCTAssertEqual(MoleIdleMotion(seed: 1), MoleIdleMotion(seed: 1))
        XCTAssertNotEqual(MoleIdleMotion(seed: 1), MoleIdleMotion(seed: 2))
    }

    func test_moleIDSeed_isStable() {
        let id = UUID()

        XCTAssertEqual(MoleIdleMotion(moleID: id), MoleIdleMotion(moleID: id))
    }

    func test_bobOffset_staysWithinAmplitude_andIsPeriodic() {
        let motion = MoleIdleMotion(seed: 3)

        for step in 0..<50 {
            let time = Double(step) * 0.05
            XCTAssertLessThanOrEqual(abs(motion.bobOffset(at: time, amplitude: 0.1)), 0.1 + 1e-9)
            XCTAssertEqual(
                motion.bobOffset(at: time),
                motion.bobOffset(at: time + MoleIdleMotion.bobPeriod),
                accuracy: 1e-9
            )
        }
    }

    func test_popCurve_startsSquashed_overshootsTo115_andSettlesAtRest() {
        let steps = MolePopCurve.steps

        XCTAssertLessThan(steps.first!.scaleY, 1)
        XCTAssertEqual(steps.map(\.scaleY).max(), 1.15)
        XCTAssertEqual(steps.last!.scaleX, 1)
        XCTAssertEqual(steps.last!.scaleY, 1)
        XCTAssertLessThan(MolePopCurve.totalDuration, 0.5)
    }

    @MainActor
    func test_viewModel_stopsIdleAnimating_onceHit() {
        let viewModel = MoleViewModel(mole: MoleModel(position: GridPosition(column: 0, row: 0)))
        XCTAssertTrue(viewModel.isIdleAnimating)

        viewModel.markHit()

        XCTAssertFalse(viewModel.isIdleAnimating)
    }
}
