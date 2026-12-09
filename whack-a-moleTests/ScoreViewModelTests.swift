import XCTest
@testable import whack_a_mole

final class ScoreViewModelTests: XCTestCase {

    func test_restoreHighScore_bringsInTheSavedBest() {
        let viewModel = ScoreViewModel()

        viewModel.restoreHighScore(750)

        XCTAssertEqual(viewModel.highScore, 750)
    }

    func test_restoreHighScore_neverLowersIt() {
        let viewModel = ScoreViewModel(score: ScoreModel(highScore: 900))

        viewModel.restoreHighScore(100)

        XCTAssertEqual(viewModel.highScore, 900)
    }

    func test_apply_updatesPointsAndCombo() {
        let viewModel = ScoreViewModel()

        viewModel.apply(ScoreModel(points: 300, combo: 2, highScore: 300))

        XCTAssertEqual(viewModel.points, 300)
        XCTAssertEqual(viewModel.combo, 2)
    }

    func test_apply_reportsANewHighScore_soItCanBeSaved() {
        let viewModel = ScoreViewModel()
        var saved: [Int] = []
        viewModel.onNewHighScore = { saved.append($0) }

        viewModel.apply(ScoreModel(points: 500, combo: 3, highScore: 500))

        XCTAssertEqual(saved, [500])
    }

    func test_apply_withoutANewBest_savesNothing() {
        let viewModel = ScoreViewModel(score: ScoreModel(highScore: 900))
        var saved: [Int] = []
        viewModel.onNewHighScore = { saved.append($0) }

        viewModel.apply(ScoreModel(points: 100, combo: 1, highScore: 100))

        XCTAssertEqual(viewModel.highScore, 900)
        XCTAssertTrue(saved.isEmpty)
    }

    func test_reset_zeroesPointsAndCombo_keepsHighScore() {
        let viewModel = ScoreViewModel()
        viewModel.apply(ScoreModel(points: 300, combo: 2, highScore: 300))

        viewModel.reset()

        XCTAssertEqual(viewModel.points, 0)
        XCTAssertEqual(viewModel.combo, 0)
        XCTAssertEqual(viewModel.highScore, 300)
    }
}
