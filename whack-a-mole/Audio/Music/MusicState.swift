import Foundation

nonisolated enum SongID: Equatable, Sendable {
    case menu
    case game
}

/// What the music should be doing right now. The game derives one of these
/// from its own state; the sequencer follows it.
nonisolated struct MusicState: Equatable, Sendable {
    var song: SongID?
    var fever = false
    /// The final seconds of a round: the band plays faster.
    var hurry = false

    static let silent = MusicState(song: nil)
    static let menu = MusicState(song: .menu)
    static let game = MusicState(song: .game)
}

nonisolated protocol MusicPlaying: Sendable {
    func setMusic(_ state: MusicState) async
}

nonisolated enum MusicLayer: Equatable, Sendable {
    /// Always playing.
    case base
    /// Only during Fever.
    case fever
}

nonisolated struct SequencedNote: Equatable, Sendable {
    let step: Int
    let midi: Int
    /// How many steps the note is held for.
    var length: Int = 1
}

nonisolated struct Track: Equatable, Sendable {
    let instrument: SynthPatch
    let layer: MusicLayer
    let notes: [SequencedNote]
}

nonisolated struct Song: Equatable, Sendable {
    let id: SongID
    let bpm: Double
    let stepsPerBeat: Int
    let length: Int
    let tracks: [Track]
}

nonisolated enum MIDI {
    static func frequency(_ note: Int) -> Double {
        440 * pow(2, Double(note - 69) / 12)
    }
}
