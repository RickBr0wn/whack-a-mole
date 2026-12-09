import XCTest
@testable import whack_a_mole

final class ScoreViewModelTests: XCTestCase {

    private var userDefaults: UserDefaults!
    private let suiteName = "ScoreViewModelTests"

    override func setUp() {
        super.setUp()
        userDefaults = UserDefaults(suiteName: suiteName)
        userDefaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        userDefaults.removePersistentDomain(forName: suiteName)
        userDefaults = nil
        super.tearDown()
    }

    func test_init_loadsPersistedHighScore_fromUserDefaults() {
        userDefaults.set(750, forKey: "highScore")

        let viewModel = ScoreViewModel(userDefaults: userDefaults)

        XCTAssertEqual(viewModel.highScore, 750)
    }

    func test_apply_updatesPointsAndCombo() {
        let viewModel = ScoreViewModel(userDefaults: userDefaults)

        viewModel.apply(ScoreModel(points: 300, combo: 2, highScore: 300))

        XCTAssertEqual(viewModel.points, 300)
        XCTAssertEqual(viewModel.combo, 2)
    }

    func test_apply_persistsNewHighScore_toUserDefaults() {
        let viewModel = ScoreViewModel(userDefaults: userDefaults)

        viewModel.apply(ScoreModel(points: 500, combo: 3, highScore: 500))

        XCTAssertEqual(userDefaults.integer(forKey: "highScore"), 500)
    }

    func test_apply_neverLowersHighScore() {
        userDefaults.set(900, forKey: "highScore")
        let viewModel = ScoreViewModel(userDefaults: userDefaults)

        viewModel.apply(ScoreModel(points: 100, combo: 1, highScore: 100))

        XCTAssertEqual(viewModel.highScore, 900)
        XCTAssertEqual(userDefaults.integer(forKey: "highScore"), 900)
    }

    func test_reset_zeroesPointsAndCombo_keepsHighScore() {
        let viewModel = ScoreViewModel(userDefaults: userDefaults)
        viewModel.apply(ScoreModel(points: 300, combo: 2, highScore: 300))

        viewModel.reset()

        XCTAssertEqual(viewModel.points, 0)
        XCTAssertEqual(viewModel.combo, 0)
        XCTAssertEqual(viewModel.highScore, 300)
    }
}
