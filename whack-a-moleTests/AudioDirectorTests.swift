import XCTest
@testable import whack_a_mole

private actor SpySoundPlayer: SoundPlaying {
    private(set) var played: [SoundCue] = []

    func play(_ cue: SoundCue) {
        played.append(cue)
    }
}

@MainActor
final class AudioDirectorTests: XCTestCase {

    private let position = GridPosition(column: 0, row: 0)
    private let id = UUID()

    func test_cues_hitAndCrack_playWhack() {
        XCTAssertEqual(AudioDirector.cues(for: .hit(id: id, kind: .mole, position: position, points: 100)), [.whack])
        XCTAssertEqual(AudioDirector.cues(for: .cracked(id: id, position: position)), [.whack])
    }

    func test_cues_bombHit_playsExplosion() {
        XCTAssertEqual(AudioDirector.cues(for: .bombHit(id: id, position: position)), [.bombExplosion])
    }

    func test_cues_roundEnded_playsGameOver() {
        XCTAssertEqual(AudioDirector.cues(for: .roundEnded(finalScore: 0)), [.gameOver])
    }

    func test_cues_silentEvents_playNothing() {
        let silent: [GameEvent] = [
            .spawned(id: id, kind: .mole, position: position),
            .escaped(id: id, kind: .mole, position: position),
            .emptyTap(position: position),
            .comboChanged(from: 0, to: 1),
            .levelUp(level: 2),
        ]
        for event in silent {
            XCTAssertTrue(AudioDirector.cues(for: event).isEmpty, "\(event)")
        }
    }

    func test_handle_playsCuesInEventOrder() async throws {
        let spy = SpySoundPlayer()
        let director = AudioDirector(player: spy)

        director.handle([
            .bombHit(id: id, position: position),
            .roundEnded(finalScore: 300),
        ])

        for _ in 0..<50 where await spy.played.count < 2 {
            try await Task.sleep(for: .milliseconds(10))
        }
        let played = await spy.played
        XCTAssertEqual(played, [.bombExplosion, .gameOver])
    }

    func test_gameViewModel_forwardsEventsToAdditionalListeners() {
        final class RecordingListener: GameEventListener {
            var received: [GameEvent] = []
            func handle(_ events: [GameEvent]) { received += events }
        }
        let listener = RecordingListener()
        let viewModel = GameViewModel(
            scoreViewModel: ScoreViewModel(userDefaults: makeIsolatedUserDefaults()),
            audioManager: AudioManager(userDefaults: makeIsolatedUserDefaults()),
            configuration: GameEngine.Configuration(spawnInterval: 1_000),
            loop: GameLoop(clock: ManualFrameClock()),
            additionalListeners: [listener]
        )
        viewModel.start()
        viewModel.spawnMole(at: position)

        viewModel.handleTap(at: position)

        XCTAssertTrue(listener.received.contains { if case .hit = $0 { true } else { false } })
        viewModel.stop()
    }
}
