import XCTest
@testable import whack_a_mole

@MainActor
final class DebugLaunchOptionsTests: XCTestCase {

    func test_screen_isNil_whenKeyMissing() {
        let options = DebugLaunchOptions(environment: [:])

        XCTAssertNil(options.screen)
        XCTAssertFalse(options.holdsOnLoading)
    }

    func test_screen_parsesEveryKnownScreen() {
        for screen in DebugScreen.allCases {
            let options = DebugLaunchOptions(environment: ["DEBUG_SCREEN": screen.rawValue])
            XCTAssertEqual(options.screen, screen)
        }
    }

    func test_screen_isCaseAndWhitespaceInsensitive() {
        let options = DebugLaunchOptions(environment: ["DEBUG_SCREEN": "  GameOver "])

        XCTAssertEqual(options.screen, .gameover)
    }

    func test_screen_isNil_forUnknownValue() {
        let options = DebugLaunchOptions(environment: ["DEBUG_SCREEN": "credits"])

        XCTAssertNil(options.screen)
    }

    func test_holdsOnLoading_isTrue_onlyForLoadingScreen() {
        XCTAssertTrue(DebugLaunchOptions(environment: ["DEBUG_SCREEN": "loading"]).holdsOnLoading)
        XCTAssertFalse(DebugLaunchOptions(environment: ["DEBUG_SCREEN": "menu"]).holdsOnLoading)
    }

    func test_gameOverSampleState_isGameOver_withSampleScore() {
        let viewModel = DebugSampleState.gameOverViewModel(audioManager: AudioManager())

        XCTAssertEqual(viewModel.state, .gameOver)
        XCTAssertEqual(viewModel.scoreViewModel.points, 2_350)
        XCTAssertEqual(viewModel.scoreViewModel.highScore, 4_100)
    }
}
