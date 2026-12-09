import XCTest
@testable import whack_a_mole

final class MusicSequencerTests: XCTestCase {

    private func collect(_ sequencer: inout MusicSequencer, seconds: Double, buffer: Double) -> [(frequency: Double, time: Double)] {
        var played: [(Double, Double)] = []
        var elapsed = 0.0
        while elapsed < seconds - 1e-12 {
            let window = min(buffer, seconds - elapsed)
            let start = elapsed
            sequencer.advance(by: window) { patch, offset in played.append((patch.frequency, start + offset)) }
            elapsed += window
        }
        return played
    }

    func test_midi_A4isConcertPitch_andOctavesDouble() {
        XCTAssertEqual(MIDI.frequency(69), 440, accuracy: 1e-9)
        XCTAssertEqual(MIDI.frequency(81), 880, accuracy: 1e-9)
        XCTAssertEqual(MIDI.frequency(60), 261.6256, accuracy: 1e-3)
    }

    func test_silence_playsNothing() {
        var sequencer = MusicSequencer()
        sequencer.apply(.silent)

        XCTAssertTrue(collect(&sequencer, seconds: 2, buffer: 0.01).isEmpty)
    }

    func test_smallBuffers_andOneBigBuffer_playTheSameNotesAtTheSameTimes() {
        var small = MusicSequencer()
        small.apply(.game)
        var big = MusicSequencer()
        big.apply(.game)

        let fromSmall = collect(&small, seconds: 4, buffer: 512.0 / 48_000)
        let fromBig = collect(&big, seconds: 4, buffer: 4)

        XCTAssertEqual(fromSmall.count, fromBig.count)
        for (a, b) in zip(fromSmall, fromBig) {
            XCTAssertEqual(a.frequency, b.frequency, accuracy: 1e-9)
            XCTAssertEqual(a.time, b.time, accuracy: 1e-6)
        }
    }

    func test_theFirstStep_playsImmediately() {
        var sequencer = MusicSequencer()
        sequencer.apply(.game)

        let played = collect(&sequencer, seconds: 0.001, buffer: 0.001)

        XCTAssertFalse(played.isEmpty)
        XCTAssertTrue(played.allSatisfy { $0.time == 0 })
    }

    func test_songLoops_soTheSecondPassRepeatsTheFirst() {
        var sequencer = MusicSequencer()
        sequencer.apply(.game)
        let loopSeconds = Double(Songs.game.length) * sequencer.secondsPerStep

        let played = collect(&sequencer, seconds: loopSeconds * 2, buffer: 0.02)
        let first = played.filter { $0.time < loopSeconds - 1e-9 }
        let second = played.filter { $0.time >= loopSeconds - 1e-9 && $0.time < loopSeconds * 2 - 1e-6 }

        XCTAssertEqual(first.count, second.count)
        XCTAssertEqual(first.map(\.frequency), second.map(\.frequency))
    }

    func test_fever_addsItsLayer() {
        var calm = MusicSequencer()
        calm.apply(.game)
        var fever = MusicSequencer()
        fever.apply(MusicState(song: .game, fever: true))

        XCTAssertGreaterThan(collect(&fever, seconds: 2, buffer: 0.02).count, collect(&calm, seconds: 2, buffer: 0.02).count)
    }

    func test_hurry_speedsTheTempoUp() {
        var sequencer = MusicSequencer()
        sequencer.apply(.game)
        let normal = sequencer.secondsPerStep

        sequencer.apply(MusicState(song: .game, hurry: true))

        XCTAssertEqual(sequencer.secondsPerStep, normal / MusicSequencer.hurryTempoScale, accuracy: 1e-12)
    }

    func test_changingFeverOrTempo_keepsTheSongsPlace_butANewSongStartsFromTheTop() {
        var sequencer = MusicSequencer()
        sequencer.apply(.game)
        _ = collect(&sequencer, seconds: 1, buffer: 0.02)
        let position = sequencer.position

        sequencer.apply(MusicState(song: .game, fever: true, hurry: true))
        XCTAssertEqual(sequencer.position, position)

        sequencer.apply(.menu)
        XCTAssertEqual(sequencer.position, 0)
    }

    func test_volume_scalesEveryNote() {
        var loud = MusicSequencer()
        loud.apply(.game)
        var quiet = MusicSequencer()
        quiet.apply(.game)
        quiet.volume = 0.5
        var loudGains: [Double] = []
        var quietGains: [Double] = []

        loud.advance(by: 0.001) { patch, _ in loudGains.append(patch.gain) }
        quiet.advance(by: 0.001) { patch, _ in quietGains.append(patch.gain) }

        XCTAssertEqual(quietGains, loudGains.map { $0 * 0.5 })
    }
}

final class SongsTests: XCTestCase {

    func test_everyNote_fallsInsideItsSong() {
        for song in [Songs.game, Songs.menu] {
            for track in song.tracks {
                for note in track.notes {
                    XCTAssertTrue((0..<song.length).contains(note.step), "\(song.id) step \(note.step)")
                    XCTAssertGreaterThan(note.length, 0)
                    XCTAssertTrue((24...96).contains(note.midi), "\(song.id) midi \(note.midi)")
                }
            }
        }
    }

    func test_gameSong_isFasterThanTheMenu_andOnlyItHasAFeverLayer() {
        XCTAssertGreaterThan(Songs.game.bpm, Songs.menu.bpm)
        XCTAssertTrue(Songs.game.tracks.contains { $0.layer == .fever })
        XCTAssertFalse(Songs.menu.tracks.contains { $0.layer == .fever })
    }

    func test_music_sitsUnderTheSoundEffects() {
        let loudestEffect = SoundCue.allCases.flatMap(SoundBank.notes(for:)).map(\.patch.gain).max() ?? 0
        for song in [Songs.game, Songs.menu] {
            for track in song.tracks {
                XCTAssertLessThan(track.instrument.gain, loudestEffect / 2, "\(song.id)")
            }
        }
    }

    func test_noMoment_needsMoreThanHalfTheMixersVoices() {
        var sequencer = MusicSequencer()
        sequencer.apply(MusicState(song: .game, fever: true))
        var perStep: [Double: Int] = [:]
        sequencer.advance(by: Double(Songs.game.length) * sequencer.secondsPerStep) { _, offset in
            perStep[(offset * 1e6).rounded(), default: 0] += 1
        }
        XCTAssertLessThanOrEqual(perStep.values.max() ?? 0, SynthMixer.maxVoices / 2)
    }
}

private actor SpyMusicPlayer: MusicPlaying {
    private(set) var states: [MusicState] = []
    func setMusic(_ state: MusicState) { states.append(state) }
}

@MainActor
final class GameMusicTests: XCTestCase {

    private func makeViewModel(roundDuration: TimeInterval? = 60, music: MusicPlaying? = nil) -> GameViewModel {
        GameViewModel(
            scoreViewModel: ScoreViewModel(userDefaults: makeIsolatedUserDefaults()),
            audioManager: makeSilentAudioManager(),
            configuration: GameEngine.Configuration(spawnInterval: 1_000, perfectWindow: 0, roundDuration: roundDuration, accuracyBonusPerPercent: 0),
            loop: GameLoop(clock: ManualFrameClock()),
            musicPlayer: music
        )
    }

    func test_beforeTheRound_isSilent() {
        XCTAssertEqual(makeViewModel().musicState, .silent)
    }

    func test_duringARound_playsTheGameSong() {
        let viewModel = makeViewModel()
        viewModel.start()

        XCTAssertEqual(viewModel.musicState, .game)
    }

    func test_paused_goesQuiet_andResumes() {
        let viewModel = makeViewModel()
        viewModel.start()

        viewModel.pause()
        XCTAssertEqual(viewModel.musicState, .silent)

        viewModel.resume()
        XCTAssertEqual(viewModel.musicState, .game)
    }

    func test_finalSeconds_hurry() {
        let viewModel = makeViewModel(roundDuration: 12)
        viewModel.start()

        viewModel.advance(by: 2.5)

        XCTAssertTrue(viewModel.musicState.hurry)
    }

    func test_endless_neverHurries() {
        let viewModel = makeViewModel(roundDuration: nil)
        viewModel.start()

        viewModel.advance(by: 100)

        XCTAssertFalse(viewModel.musicState.hurry)
    }

    func test_roundOver_isSilent() {
        let viewModel = makeViewModel(roundDuration: 1)
        viewModel.start()

        viewModel.advance(by: 2)

        XCTAssertEqual(viewModel.musicState, .silent)
    }

    func test_changes_arePushedToThePlayer_onceEach() async throws {
        let spy = SpyMusicPlayer()
        let viewModel = makeViewModel(music: spy)

        viewModel.start()
        viewModel.advance(by: 0.1)
        viewModel.advance(by: 0.1)
        viewModel.pause()

        for _ in 0..<50 where await spy.states.count < 2 {
            try await Task.sleep(for: .milliseconds(10))
        }
        let states = await spy.states
        XCTAssertEqual(states, [.game, .silent])
    }
}

final class AudioManagerMusicTests: XCTestCase {

    func test_rememberstheRequestedMusic_evenWhileMuted() async {
        let manager = makeSilentAudioManager()

        await manager.setMusic(.menu)

        let music = await manager.music
        XCTAssertEqual(music, .menu)
    }
}
