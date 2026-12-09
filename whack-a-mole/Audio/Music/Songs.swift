import Foundation

/// The band: a fairground calliope and an oom-pah rhythm section, written as
/// four-bar loops over C, F, G7, C.
nonisolated enum Songs {
    static func song(_ id: SongID) -> Song {
        switch id {
        case .menu: menu
        case .game: game
        }
    }

    private static let stepsPerBar = 16
    private static let bars = 4

    // MARK: Instruments

    private static let bass = SynthPatch(
        waveform: .triangle, frequency: 0,
        envelope: Envelope(attack: 0.005, decay: 0.12, sustain: 0.6, release: 0.06),
        cutoff: 900, gain: 0.42
    )
    private static let pah = SynthPatch(
        waveform: .square, frequency: 0,
        envelope: Envelope(attack: 0.003, decay: 0.08, sustain: 0.2, release: 0.04),
        cutoff: 1_600, gain: 0.07
    )
    private static let calliope = SynthPatch(
        waveform: .triangle, frequency: 0,
        envelope: Envelope(attack: 0.01, decay: 0.1, sustain: 0.7, release: 0.06),
        cutoff: 4_000, gain: 0.2
    )
    private static let pipeOctave = SynthPatch(
        waveform: .sine, frequency: 0,
        envelope: Envelope(attack: 0.01, decay: 0.1, sustain: 0.5, release: 0.05),
        gain: 0.07
    )
    private static let feverLead = SynthPatch(
        waveform: .square, frequency: 0,
        envelope: Envelope(attack: 0.003, decay: 0.06, sustain: 0.5, release: 0.03),
        cutoff: 3_000, gain: 0.06
    )
    private static let hat = SynthPatch(
        waveform: .noise, frequency: 1,
        envelope: Envelope(attack: 0.001, decay: 0.03, sustain: 0, release: 0.01),
        cutoff: 9_000, gain: 0.09
    )
    private static let snare = SynthPatch(
        waveform: .noise, frequency: 1,
        envelope: Envelope(attack: 0.001, decay: 0.09, sustain: 0, release: 0.02),
        cutoff: 3_500, gain: 0.16
    )

    // MARK: Harmony

    /// Per bar: the "oom" roots on beats 1 and 3, and the "pah" chord on 2 and 4.
    private static let roots: [(Int, Int)] = [(36, 43), (41, 36), (43, 38), (36, 43)]
    private static let chords: [[Int]] = [[52, 55, 60], [53, 57, 60], [53, 55, 59], [52, 55, 60]]

    private static func oom(octaveShift: Int = 0) -> [SequencedNote] {
        roots.enumerated().flatMap { bar, pair in
            [
                SequencedNote(step: bar * stepsPerBar, midi: pair.0 + octaveShift, length: 3),
                SequencedNote(step: bar * stepsPerBar + 8, midi: pair.1 + octaveShift, length: 3),
            ]
        }
    }

    private static func pahs() -> [SequencedNote] {
        chords.enumerated().flatMap { bar, chord in
            [4, 12].flatMap { beat in
                chord.map { SequencedNote(step: bar * stepsPerBar + beat, midi: $0, length: 2) }
            }
        }
    }

    /// A melody written one entry per eighth note, where nil holds the
    /// previous note on (up to a half bar).
    private static func melody(_ eighths: [Int?], transpose: Int = 0) -> [SequencedNote] {
        var notes: [SequencedNote] = []
        for (index, pitch) in eighths.enumerated() {
            guard let pitch else { continue }
            let next = eighths[(index + 1)...].firstIndex { $0 != nil } ?? eighths.count
            let held = eighths[(index + 1)..<next].isEmpty ? 2 : min(8, (next - index) * 2)
            notes.append(SequencedNote(step: index * 2, midi: pitch + transpose, length: held))
        }
        return notes
    }

    private static func everyStep(_ steps: [Int], midi: Int = 60) -> [SequencedNote] {
        (0..<bars).flatMap { bar in steps.map { SequencedNote(step: bar * stepsPerBar + $0, midi: midi) } }
    }

    // MARK: Songs

    private static let gameMelody: [Int?] = [
        67, 64, 67, 72, 71, 69, 67, nil,
        65, 69, 72, 69, 65, 64, 65, nil,
        67, 71, 74, 71, 67, 65, 62, nil,
        64, 67, 72, 67, 64, nil, 60, nil,
    ]

    private static let menuMelody: [Int?] = [
        72, nil, 71, 72, 74, nil, 72, nil,
        69, nil, 72, nil, 77, nil, 76, 74,
        74, nil, 71, nil, 67, nil, 69, 71,
        72, nil, nil, nil, 67, nil, nil, nil,
    ]

    static let game = Song(
        id: .game, bpm: 132, stepsPerBeat: 4, length: stepsPerBar * bars,
        tracks: [
            Track(instrument: bass, layer: .base, notes: oom()),
            Track(instrument: pah, layer: .base, notes: pahs()),
            Track(instrument: calliope, layer: .base, notes: melody(gameMelody)),
            Track(instrument: pipeOctave, layer: .base, notes: melody(gameMelody, transpose: 12)),
            Track(instrument: feverLead, layer: .fever, notes: melody(gameMelody, transpose: 12)),
            Track(instrument: hat, layer: .fever, notes: everyStep([2, 6, 10, 14])),
            Track(instrument: snare, layer: .fever, notes: everyStep([4, 12])),
        ]
    )

    static let menu = Song(
        id: .menu, bpm: 104, stepsPerBeat: 4, length: stepsPerBar * bars,
        tracks: [
            Track(instrument: bass, layer: .base, notes: oom()),
            Track(instrument: pah, layer: .base, notes: pahs()),
            Track(instrument: calliope, layer: .base, notes: melody(menuMelody)),
            Track(instrument: pipeOctave, layer: .base, notes: melody(menuMelody, transpose: 12)),
        ]
    )
}
