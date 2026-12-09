import XCTest
@testable import whack_a_mole

@MainActor
final class BombViewModelTests: XCTestCase {

    func test_freshBomb_isMenacing() {
        let viewModel = BombViewModel(bomb: BombModel(position: GridPosition(column: 0, row: 0)))

        XCTAssertFalse(viewModel.isExploded)
        XCTAssertEqual(viewModel.expression, .menacing)
    }

    func test_explode_marksExplodedAndChangesExpression() {
        let viewModel = BombViewModel(bomb: BombModel(position: GridPosition(column: 0, row: 0)))

        viewModel.explode()

        XCTAssertTrue(viewModel.isExploded)
        XCTAssertEqual(viewModel.expression, .exploded)
    }

    func test_riseDuration_matchesTheEngineTelegraph() {
        let viewModel = BombViewModel(bomb: BombModel(position: GridPosition(column: 0, row: 0)))

        XCTAssertEqual(viewModel.riseDuration, 0.25)
    }
}

final class BombSignalsTests: XCTestCase {

    func test_eyes_glowForMostOfEachBlinkPeriod() {
        XCTAssertTrue(BombSignals.eyesGlowing(at: 0))
        XCTAssertTrue(BombSignals.eyesGlowing(at: 0.3))
        XCTAssertFalse(BombSignals.eyesGlowing(at: 0.4))
        XCTAssertTrue(BombSignals.eyesGlowing(at: 0.5))
    }

    func test_sparkScale_staysBetween075And125() {
        for step in 0..<100 {
            let scale = BombSignals.sparkScale(at: Double(step) * 0.013)
            XCTAssertGreaterThanOrEqual(scale, 0.75 - 1e-9)
            XCTAssertLessThanOrEqual(scale, 1.25 + 1e-9)
        }
    }
}
