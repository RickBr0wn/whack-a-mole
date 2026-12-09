import Foundation

/// Steps through a song in time with the audio. It runs on the audio thread,
/// once per buffer, and reports each note with its exact offset into that
/// buffer, so the beat never drifts the way timer-driven music does.
nonisolated struct MusicSequencer: Sendable {
    static let hurryTempoScale = 1.18
    /// Notes ring for most of their length, leaving a little air between them.
    static let articulation = 0.85
    /// Sits the band about 5 dB under the sound effects, measured by
    /// rendering the songs and the hit sound offline and comparing RMS.
    static let mixLevel = 0.55

    private(set) var song: Song?
    private(set) var fever = false
    private(set) var tempoScale = 1.0
    /// Position in steps, within the song's loop.
    private(set) var position = 0.0
    var volume = 1.0

    mutating func apply(_ state: MusicState) {
        if state.song != song?.id {
            song = state.song.map(Songs.song)
            position = 0
        }
        fever = state.fever
        tempoScale = state.hurry ? Self.hurryTempoScale : 1
    }

    var secondsPerStep: Double {
        guard let song else { return 0 }
        return 60 / (song.bpm * tempoScale) / Double(song.stepsPerBeat)
    }

    /// Moves `seconds` forward, calling `play` for every note whose step
    /// starts in that window, with how far into the window it starts.
    mutating func advance(by seconds: Double, play: (SynthPatch, TimeInterval) -> Void) {
        guard let song, seconds > 0 else { return }
        let stepDuration = secondsPerStep
        let end = position + seconds / stepDuration
        var step = position.rounded(.up)
        while step < end {
            let index = Int(step) % song.length
            let offset = (step - position) * stepDuration
            for track in song.tracks where track.layer == .base || fever {
                for note in track.notes where note.step == index {
                    var patch = track.instrument
                    patch.frequency = MIDI.frequency(note.midi)
                    patch.hold = Double(note.length) * stepDuration * Self.articulation
                    patch.gain *= volume * Self.mixLevel
                    play(patch, offset)
                }
            }
            step += 1
        }
        position = end.truncatingRemainder(dividingBy: Double(song.length))
    }
}
