import XCTest
@testable import whack_a_mole

@MainActor
private final class RecordingHapticPlayer: HapticPlaying {
    private(set) var played: [HapticFeedback] = []

    func play(_ feedback: HapticFeedback) {
        played.append(feedback)
    }
}

@MainActor
final class HapticsDirectorTests: XCTestCase {

    private let spot = GridPosition(column: 0, row: 2)

    private func makeSettings(enabled: Bool? = nil) -> HapticsSettings {
        let settings = HapticsSettings(userDefaults: makeIsolatedUserDefaults())
        if let enabled { settings.isEnabled = enabled }
        return settings
    }

    func test_mapping_followsTheDesignBible() {
        XCTAssertEqual(HapticsDirector.feedback(for: .hit(id: UUID(), kind: .mole, position: spot, points: 100)), [.mediumImpact])
        XCTAssertEqual(HapticsDirector.feedback(for: .cracked(id: UUID(), position: spot)), [.rigidImpact])
        XCTAssertEqual(HapticsDirector.feedback(for: .emptyTap(position: spot)), [.lightImpact])
        XCTAssertEqual(HapticsDirector.feedback(for: .bombHit(id: UUID(), position: spot)), [.error, .heavyImpact])
    }

    func test_mapping_quietEvents_playNothing() {
        XCTAssertTrue(HapticsDirector.feedback(for: .levelUp(level: 3)).isEmpty)
        XCTAssertTrue(HapticsDirector.feedback(for: .comboChanged(from: 3, to: 0)).isEmpty)
        XCTAssertTrue(HapticsDirector.feedback(for: .escaped(id: UUID(), kind: .mole, position: spot)).isEmpty)
        XCTAssertTrue(HapticsDirector.feedback(for: .roundEnded(finalScore: 0)).isEmpty)
    }

    func test_handle_playsEachEventsHaptics_inOrder() {
        let player = RecordingHapticPlayer()
        let director = HapticsDirector(player: player, settings: makeSettings())

        director.handle([.emptyTap(position: spot), .bombHit(id: UUID(), position: spot)])

        XCTAssertEqual(player.played, [.lightImpact, .error, .heavyImpact])
    }

    func test_handle_playsNothing_whenHapticsAreOff() {
        let player = RecordingHapticPlayer()
        let director = HapticsDirector(player: player, settings: makeSettings(enabled: false))

        director.handle([.hit(id: UUID(), kind: .mole, position: spot, points: 100)])

        XCTAssertTrue(player.played.isEmpty)
    }

    func test_settings_defaultToOn_andPersist() {
        let defaults = makeIsolatedUserDefaults()
        let settings = HapticsSettings(userDefaults: defaults)

        XCTAssertTrue(settings.isEnabled)
        settings.isEnabled = false
        XCTAssertFalse(HapticsSettings(userDefaults: defaults).isEnabled)
    }

    func test_gameViewModel_playsHapticsForTaps() {
        let player = RecordingHapticPlayer()
        let viewModel = GameViewModel(
            scoreViewModel: ScoreViewModel(userDefaults: makeIsolatedUserDefaults()),
            audioManager: makeSilentAudioManager(),
            loop: GameLoop(clock: ManualFrameClock()),
            hapticPlayer: player
        )
        viewModel.start()

        viewModel.handleTap(at: spot)

        XCTAssertEqual(player.played, [.lightImpact])
    }
}
