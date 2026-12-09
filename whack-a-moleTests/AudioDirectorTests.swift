import XCTest
@testable import whack_a_mole

private actor SpySoundPlayer: SoundPlaying {
    private(set) var played: [SoundRequest] = []

    func play(_ request: SoundRequest) {
        played.append(request)
    }
}

@MainActor
final class AudioDirectorTests: XCTestCase {

    private let position = GridPosition(column: 0, row: 0)
    private let id = UUID()

    func test_cues_eachEventHasItsSound() {
        XCTAssertEqual(AudioDirector.cues(for: .hit(id: id, kind: .mole, position: position, points: 100)), [.hit])
        XCTAssertEqual(AudioDirector.cues(for: .hit(id: id, kind: .hatMole, position: position, points: 250)), [.hit])
        XCTAssertEqual(AudioDirector.cues(for: .cracked(id: id, position: position)), [.helmetClank])
        XCTAssertEqual(AudioDirector.cues(for: .bombHit(id: id, position: position)), [.bombBlast])
        XCTAssertEqual(AudioDirector.cues(for: .emptyTap(position: position)), [.miss])
        XCTAssertEqual(AudioDirector.cues(for: .heartLost(remaining: 2)), [.heartLost])
        XCTAssertEqual(AudioDirector.cues(for: .feverStarted(duration: 8)), [.feverFanfare])
        XCTAssertEqual(AudioDirector.cues(for: .perfect(id: id, position: position, bonus: 50)), [.perfect])
        XCTAssertEqual(AudioDirector.cues(for: .roundEnded(finalScore: 0)), [.roundOver])
    }

    func test_cues_specialMoles_layerTheirOwnSoundOverTheHit() {
        XCTAssertEqual(AudioDirector.cues(for: .hit(id: id, kind: .goldenMole, position: position, points: 500)), [.hit, .goldenChime])
        XCTAssertEqual(AudioDirector.cues(for: .hit(id: id, kind: .iceMole, position: position, points: 150)), [.hit, .iceShimmer])
    }

    func test_cues_silentEvents_playNothing() {
        let silent: [GameEvent] = [
            .spawned(id: id, kind: .mole, position: position),
            .escaped(id: id, kind: .mole, position: position),
            .comboChanged(from: 0, to: 1),
            .levelUp(level: 2),
            .feverEnded,
        ]
        for event in silent {
            XCTAssertTrue(AudioDirector.cues(for: event).isEmpty, "\(event)")
        }
    }

    func test_comboPitch_climbsASemitoneEveryFiveHits_andTopsOut() {
        XCTAssertEqual(AudioDirector.comboPitch(0), 1)
        XCTAssertEqual(AudioDirector.comboPitch(4), 1)
        XCTAssertEqual(AudioDirector.comboPitch(5), pow(2, 1.0 / 12), accuracy: 1e-9)
        XCTAssertEqual(AudioDirector.comboPitch(35), pow(2, 7.0 / 12), accuracy: 1e-9)
        XCTAssertEqual(AudioDirector.comboPitch(500), pow(2, 7.0 / 12), accuracy: 1e-9)
    }

    func test_requests_pitchTheHit_byTheComboFromTheSameBatch() {
        let requests = AudioDirector.requests(for: [
            .hit(id: id, kind: .goldenMole, position: position, points: 500),
            .comboChanged(from: 9, to: 10),
        ])

        XCTAssertEqual(requests, [
            SoundRequest(cue: .hit, pitch: AudioDirector.comboPitch(10)),
            SoundRequest(cue: .goldenChime, pitch: 1),
        ])
    }

    func test_handle_playsRequestsInEventOrder() async throws {
        let spy = SpySoundPlayer()
        let director = AudioDirector(player: spy)

        director.handle([
            .bombHit(id: id, position: position),
            .roundEnded(finalScore: 300),
        ])

        for _ in 0..<50 where await spy.played.count < 2 {
            try await Task.sleep(for: .milliseconds(10))
        }
        let played = await spy.played.map(\.cue)
        XCTAssertEqual(played, [.bombBlast, .roundOver])
    }

    func test_gameViewModel_forwardsEventsToAdditionalListeners() {
        final class RecordingListener: GameEventListener {
            var received: [GameEvent] = []
            func handle(_ events: [GameEvent]) { received += events }
        }
        let listener = RecordingListener()
        let viewModel = GameViewModel(
            scoreViewModel: ScoreViewModel(userDefaults: makeIsolatedUserDefaults()),
            audioManager: makeSilentAudioManager(),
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
