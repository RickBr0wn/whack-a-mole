import XCTest
@testable import whack_a_mole

final class MoleViewModelTests: XCTestCase {

    func test_markHit_setsIsHitToTrue() {
        let viewModel = MoleViewModel(mole: MoleModel(position: GridPosition(column: 0, row: 0)))

        viewModel.markHit()

        XCTAssertTrue(viewModel.isHit)
    }

    func test_markCracked_setsIsCrackedToTrue() {
        let viewModel = MoleViewModel(
            mole: MoleModel(position: GridPosition(column: 0, row: 0), wearsHat: true)
        )

        viewModel.markCracked()

        XCTAssertTrue(viewModel.isCracked)
        XCTAssertFalse(viewModel.isHit)
    }
}

@MainActor
final class MoleExpressionTests: XCTestCase {

    private let position = GridPosition(column: 0, row: 0)

    func test_expression_isIdle_forFreshMole() {
        XCTAssertEqual(MoleViewModel(mole: MoleModel(position: position)).expression, .idle)
    }

    func test_expression_isSurprised_whenHatCracked() {
        let viewModel = MoleViewModel(mole: MoleModel(position: position, wearsHat: true))

        viewModel.markCracked()

        XCTAssertEqual(viewModel.expression, .surprised)
    }

    func test_expression_isHit_afterWhack_evenIfCracked() {
        let viewModel = MoleViewModel(mole: MoleModel(position: position, wearsHat: true))
        viewModel.markCracked()

        viewModel.markHit()

        XCTAssertEqual(viewModel.expression, .hit)
    }
}

@MainActor
final class MoleHeadgearTests: XCTestCase {

    private let position = GridPosition(column: 0, row: 0)

    func test_regularMole_wearsHardHat() {
        XCTAssertEqual(MoleViewModel(mole: MoleModel(position: position)).headgear, .hardHat)
    }

    func test_helmetMole_wearsIntactHelmet_beforeAnyHit() {
        let viewModel = MoleViewModel(mole: MoleModel(position: position, wearsHat: true))

        XCTAssertEqual(viewModel.headgear, .armyHelmet(dented: false))
    }

    func test_helmetMole_helmetDents_onFirstHit() {
        let viewModel = MoleViewModel(mole: MoleModel(position: position, wearsHat: true))

        viewModel.markCracked()

        XCTAssertEqual(viewModel.headgear, .armyHelmet(dented: true))
    }

    func test_helmetMole_staysDented_whenFinallyWhacked() {
        let viewModel = MoleViewModel(mole: MoleModel(position: position, wearsHat: true))
        viewModel.markCracked()

        viewModel.markHit()

        XCTAssertEqual(viewModel.headgear, .armyHelmet(dented: true))
    }
}
