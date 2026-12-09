import XCTest
@testable import whack_a_mole

final class BoardGrowthTests: XCTestCase {

    func test_stagesOneToThree_useTheThreeByThreeBoard() {
        for number in 1...3 {
            let configuration = StageCatalog.stage(number)!.rules.configuration
            XCTAssertEqual(configuration.gridColumns, 3, "stage \(number)")
            XCTAssertEqual(configuration.gridRows, 3, "stage \(number)")
        }
    }

    func test_fromStageFour_theBoardIsFourHolesWide() {
        for number in 4...10 {
            let configuration = StageCatalog.stage(number)!.rules.configuration
            XCTAssertEqual(configuration.gridColumns, 4, "stage \(number)")
            XCTAssertEqual(configuration.gridRows, 3, "stage \(number)")
        }
    }

    func test_otherModes_keepTheStandardBoard() {
        XCTAssertEqual(ModeRules.endless.configuration.gridColumns, 3)
        XCTAssertEqual(ModeRules.daily(DailyDate(year: 2026, month: 12, day: 9)).configuration.gridColumns, 3)
    }

    func test_wideBoard_spawnsInEveryColumn() {
        var engine = GameEngine(configuration: StageCatalog.stage(4)!.rules.configuration, generator: SeededGenerator(seed: 3))
        engine.start()

        XCTAssertEqual(engine.allPositions.count, 12)
        let spawned = engine.advance(by: 60).compactMap { event -> Int? in
            if case .spawned(_, _, let position) = event { position.column } else { nil }
        }
        XCTAssertEqual(Set(spawned), [0, 1, 2, 3])
    }

    func test_wideBoard_cellsAreNarrower_inTheSameSpace() {
        let space = CGSize(width: 500, height: 300)

        let standard = BoardLayout(fitting: space, columns: 3, rows: 3)
        let wide = BoardLayout(fitting: space, columns: 4, rows: 3)

        XCTAssertLessThanOrEqual(wide.cellWidth, standard.cellWidth)
        XCTAssertLessThanOrEqual(wide.gridSize.width, space.width + 1e-9)
    }

    @MainActor
    func test_gameViewModel_reportsItsGridSize() {
        let viewModel = GameViewModel(rules: StageCatalog.stage(5)!.rules, scoreViewModel: ScoreViewModel(), audioManager: makeSilentAudioManager(), countdown: .none)

        XCTAssertEqual(viewModel.gridColumns, 4)
        XCTAssertEqual(viewModel.gridRows, 3)
    }
}

final class GameScreenLayoutTests: XCTestCase {

    func test_everythingFitsAcrossTheScreen() {
        for width in [568.0, 650, 750, 900] {
            let layout = GameScreenLayout(screenWidth: width, naturalMachineWidth: 2_000)
            let total = layout.machineWidth + 2 * layout.sideWidth + 2 * GameScreenLayout.spacing
            XCTAssertLessThanOrEqual(total, width + 1e-9, "width \(width)")
            XCTAssertGreaterThanOrEqual(layout.sideWidth, GameScreenLayout.minimumSideWidth - 1e-9, "width \(width)")
        }
    }

    func test_aSmallBoard_keepsItsNaturalWidth() {
        let layout = GameScreenLayout(screenWidth: 900, naturalMachineWidth: 400)

        XCTAssertEqual(layout.machineWidth, 400)
        XCTAssertEqual(layout.sideWidth, 238)
    }

    func test_theCabinet_neverTakesMoreThanTwoThirds() {
        let layout = GameScreenLayout(screenWidth: 1_200, naturalMachineWidth: 5_000)

        XCTAssertEqual(layout.machineWidth, 1_200 * GameScreenLayout.maximumMachineShare, accuracy: 1e-9)
    }

    func test_aTinyScreen_neverGoesNegative() {
        let layout = GameScreenLayout(screenWidth: 100, naturalMachineWidth: 400)

        XCTAssertGreaterThanOrEqual(layout.machineWidth, 0)
        XCTAssertGreaterThanOrEqual(layout.sideWidth, 0)
    }
}
