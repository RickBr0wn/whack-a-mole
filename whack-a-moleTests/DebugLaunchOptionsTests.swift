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

    func test_showsGallery_isTrue_onlyForGalleryScreen() {
        XCTAssertTrue(DebugLaunchOptions(environment: ["DEBUG_SCREEN": "gallery"]).showsGallery)
        XCTAssertFalse(DebugLaunchOptions(environment: ["DEBUG_SCREEN": "game"]).showsGallery)
    }

    func test_holdsOnLoading_isTrue_onlyForLoadingScreen() {
        XCTAssertTrue(DebugLaunchOptions(environment: ["DEBUG_SCREEN": "loading"]).holdsOnLoading)
        XCTAssertFalse(DebugLaunchOptions(environment: ["DEBUG_SCREEN": "menu"]).holdsOnLoading)
    }

    func test_autoplay_parsesTruthyValues() {
        for value in ["1", "true", "YES"] {
            XCTAssertTrue(DebugLaunchOptions(environment: ["DEBUG_AUTOPLAY": value]).autoplay, value)
        }
        XCTAssertFalse(DebugLaunchOptions(environment: ["DEBUG_AUTOPLAY": "0"]).autoplay)
        XCTAssertFalse(DebugLaunchOptions(environment: [:]).autoplay)
    }

    func test_autoplayBot_existsOnlyWhenAutoplayEnabled() {
        XCTAssertNotNil(DebugLaunchOptions(environment: ["DEBUG_AUTOPLAY": "1"]).autoplayBot)
        XCTAssertNil(DebugLaunchOptions(environment: [:]).autoplayBot)
    }

    func test_seed_parsesUnsignedInteger() {
        XCTAssertEqual(DebugLaunchOptions(environment: ["DEBUG_SEED": " 42 "]).seed, 42)
        XCTAssertNil(DebugLaunchOptions(environment: ["DEBUG_SEED": "abc"]).seed)
    }

    func test_generator_isSeeded_whenSeedGiven() {
        let options = DebugLaunchOptions(environment: ["DEBUG_SEED": "42"])

        XCTAssertEqual(options.generator, SeededGenerator(seed: 42))
    }

    func test_gameOverSampleState_isGameOver_withSampleScore() {
        let viewModel = DebugSampleState.gameOverViewModel(audioManager: makeSilentAudioManager())

        XCTAssertEqual(viewModel.state, .gameOver)
        XCTAssertEqual(viewModel.roundSummary.stats.accuracyPercent, 66)
        XCTAssertEqual(viewModel.scoreViewModel.points, 1_100 + 660)
        XCTAssertEqual(viewModel.scoreViewModel.highScore, 4_100)
    }
}

final class ExpertAutoplayTests: XCTestCase {
    func test_expertAutoplay_usesTheNeverMissingBot() {
        let options = DebugLaunchOptions(environment: ["DEBUG_AUTOPLAY": "expert"])

        XCTAssertTrue(options.autoplay)
        XCTAssertEqual(options.autoplayBot?.skill, .expert)
        XCTAssertEqual(AutoplayBot.Skill.expert.missChance, 0)
    }

    func test_plainAutoplay_staysHuman() {
        XCTAssertEqual(DebugLaunchOptions(environment: ["DEBUG_AUTOPLAY": "1"]).autoplayBot?.skill, .human)
    }
}
