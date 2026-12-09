import Foundation

/// One synth note within a sound, starting `delay` seconds after the cue.
nonisolated struct SoundNote: Equatable, Sendable {
    let patch: SynthPatch
    var delay: TimeInterval = 0
}

/// The game's sound design: every cue as a recipe of synthesized notes.
nonisolated enum SoundBank {
    static func notes(for cue: SoundCue) -> [SoundNote] {
        switch cue {
        case .hit: hit
        case .miss: miss
        case .helmetClank: helmetClank
        case .bombBlast: bombBlast
        case .goldenChime: arpeggio([1_047, 1_319, 1_568, 2_093], waveform: .sine, step: 0.06, decay: 0.45, gain: 0.26)
        case .iceShimmer: iceShimmer
        case .heartLost: heartLost
        case .feverFanfare: feverFanfare
        case .perfect: perfect
        case .roundOver: roundOver
        case .buttonClick: buttonClick
        case .starDing: starDing
        case .coinClink: coinClink
        case .kingRoar: kingRoar
        case .victoryFanfare: victoryFanfare
        case .toySqueak: toySqueak
        case .panClang: panClang
        case .chickenSquawk: chickenSquawk
        }
    }

    private static func envelope(attack: TimeInterval = 0.002, decay: TimeInterval, sustain: Double = 0, release: TimeInterval = 0.02) -> Envelope {
        Envelope(attack: attack, decay: decay, sustain: sustain, release: release)
    }

    /// Thump (filtered noise), punch (falling sine) and a squeak rising off the top.
    private static let hit: [SoundNote] = [
        SoundNote(patch: SynthPatch(waveform: .noise, frequency: 1, envelope: envelope(decay: 0.08), hold: 0.09, cutoff: 500, gain: 0.9)),
        SoundNote(patch: SynthPatch(waveform: .sine, frequency: 170, endFrequency: 60, sweepDuration: 0.09, envelope: envelope(decay: 0.1), hold: 0.1, gain: 0.7)),
        SoundNote(patch: SynthPatch(waveform: .triangle, frequency: 700, endFrequency: 1_400, sweepDuration: 0.08, envelope: envelope(decay: 0.1), hold: 0.1, cutoff: 3_500, gain: 0.32), delay: 0.015),
    ]

    /// A rubber "squee-eak": a pinched sine bending up then sagging, on a soft thump.
    private static let toySqueak: [SoundNote] = [
        SoundNote(patch: SynthPatch(waveform: .noise, frequency: 1, envelope: envelope(decay: 0.05), hold: 0.05, cutoff: 400, gain: 0.5)),
        SoundNote(patch: SynthPatch(waveform: .sine, frequency: 1_300, endFrequency: 2_300, sweepDuration: 0.07, envelope: envelope(decay: 0.08, sustain: 0.5), hold: 0.07, gain: 0.3)),
        SoundNote(patch: SynthPatch(waveform: .sine, frequency: 2_300, endFrequency: 1_200, sweepDuration: 0.12, envelope: envelope(decay: 0.13), hold: 0.12, gain: 0.28), delay: 0.07),
    ]

    /// A cast-iron "BONG": inharmonic partials ringing out over a smack of noise.
    private static let panClang: [SoundNote] = [
        SoundNote(patch: SynthPatch(waveform: .noise, frequency: 1, envelope: envelope(decay: 0.04), hold: 0.04, cutoff: 4_000, gain: 0.4)),
        SoundNote(patch: SynthPatch(waveform: .triangle, frequency: 392, envelope: envelope(decay: 0.5), hold: 0.5, cutoff: 3_000, gain: 0.32)),
        SoundNote(patch: SynthPatch(waveform: .sine, frequency: 1_043, envelope: envelope(decay: 0.4), hold: 0.4, gain: 0.2)),
        SoundNote(patch: SynthPatch(waveform: .sine, frequency: 1_877, envelope: envelope(decay: 0.25), hold: 0.25, gain: 0.12)),
    ]

    /// A rubber chicken's strangled "bwaaark": a nasal saw honking up then collapsing.
    private static let chickenSquawk: [SoundNote] = [
        SoundNote(patch: SynthPatch(waveform: .saw, frequency: 620, endFrequency: 980, sweepDuration: 0.05, envelope: envelope(decay: 0.06, sustain: 0.8), hold: 0.05, cutoff: 2_200, gain: 0.26)),
        SoundNote(patch: SynthPatch(waveform: .saw, frequency: 980, endFrequency: 420, sweepDuration: 0.2, envelope: envelope(decay: 0.22, sustain: 0.3), hold: 0.2, cutoff: 1_800, gain: 0.24), delay: 0.05),
        SoundNote(patch: SynthPatch(waveform: .square, frequency: 990, endFrequency: 430, sweepDuration: 0.2, envelope: envelope(decay: 0.22), hold: 0.2, cutoff: 1_400, gain: 0.08), delay: 0.05),
    ]

    /// A dry wood-block knock.
    private static let miss: [SoundNote] = [
        SoundNote(patch: SynthPatch(waveform: .sine, frequency: 540, endFrequency: 480, sweepDuration: 0.05, envelope: envelope(decay: 0.05), hold: 0.05, gain: 0.35)),
        SoundNote(patch: SynthPatch(waveform: .noise, frequency: 1, envelope: envelope(decay: 0.015), hold: 0.02, cutoff: 1_800, gain: 0.25)),
    ]

    /// Two inharmonic square partials ring like struck metal over a thump.
    private static let helmetClank: [SoundNote] = [
        SoundNote(patch: SynthPatch(waveform: .square, frequency: 1_250, envelope: envelope(decay: 0.28), hold: 0.28, cutoff: 5_000, gain: 0.16)),
        SoundNote(patch: SynthPatch(waveform: .square, frequency: 1_873, envelope: envelope(decay: 0.2), hold: 0.2, cutoff: 6_000, gain: 0.12)),
        SoundNote(patch: SynthPatch(waveform: .noise, frequency: 1, envelope: envelope(decay: 0.04), hold: 0.05, cutoff: 900, gain: 0.6)),
    ]

    /// A long noise roar over a sub-bass drop.
    private static let bombBlast: [SoundNote] = [
        SoundNote(patch: SynthPatch(waveform: .noise, frequency: 1, envelope: envelope(decay: 0.7, release: 0.1), hold: 0.7, cutoff: 900, gain: 1)),
        SoundNote(patch: SynthPatch(waveform: .sine, frequency: 110, endFrequency: 32, sweepDuration: 0.6, envelope: envelope(decay: 0.65), hold: 0.65, gain: 0.9)),
        SoundNote(patch: SynthPatch(waveform: .noise, frequency: 1, envelope: envelope(decay: 0.05), hold: 0.06, cutoff: 4_000, gain: 0.5)),
    ]

    /// High notes tumbling down with a breath of filtered air.
    private static let iceShimmer: [SoundNote] =
        arpeggio([3_136, 2_794, 2_637, 2_349], waveform: .sine, step: 0.035, decay: 0.3, gain: 0.14)
        + [SoundNote(patch: SynthPatch(waveform: .noise, frequency: 1, envelope: envelope(attack: 0.05, decay: 0.3), hold: 0.35, cutoff: 6_500, gain: 0.08))]

    /// The sad-trombone "wah-wah": two falling, filtered square notes.
    private static let heartLost: [SoundNote] = [
        SoundNote(patch: SynthPatch(waveform: .square, frequency: 330, endFrequency: 262, sweepDuration: 0.3, envelope: Envelope(attack: 0.01, decay: 0.1, sustain: 0.7, release: 0.08), hold: 0.3, cutoff: 1_300, gain: 0.26)),
        SoundNote(patch: SynthPatch(waveform: .square, frequency: 247, endFrequency: 165, sweepDuration: 0.45, envelope: Envelope(attack: 0.01, decay: 0.1, sustain: 0.7, release: 0.15), hold: 0.45, cutoff: 1_000, gain: 0.26), delay: 0.36),
    ]

    /// A brassy rising "ta-da-da-DAAA" in G major.
    private static let feverFanfare: [SoundNote] =
        arpeggio([392, 523, 659], waveform: .saw, step: 0.1, decay: 0.09, gain: 0.2, cutoff: 2_600)
        + [SoundNote(patch: SynthPatch(waveform: .saw, frequency: 784, envelope: Envelope(attack: 0.01, decay: 0.1, sustain: 0.6, release: 0.25), hold: 0.45, cutoff: 3_000, gain: 0.22), delay: 0.3)]

    private static let perfect: [SoundNote] = [
        SoundNote(patch: SynthPatch(waveform: .sine, frequency: 2_093, endFrequency: 2_637, sweepDuration: 0.05, envelope: envelope(decay: 0.14), hold: 0.14, gain: 0.18)),
    ]

    /// A descending "time's up" jingle landing on a low held note.
    private static let roundOver: [SoundNote] =
        arpeggio([784, 659, 523], waveform: .triangle, step: 0.15, decay: 0.16, gain: 0.3, cutoff: 3_000)
        + [SoundNote(patch: SynthPatch(waveform: .triangle, frequency: 262, envelope: Envelope(attack: 0.01, decay: 0.15, sustain: 0.6, release: 0.3), hold: 0.5, cutoff: 2_000, gain: 0.32), delay: 0.45)]

    private static let buttonClick: [SoundNote] = [
        SoundNote(patch: SynthPatch(waveform: .sine, frequency: 1_800, envelope: envelope(decay: 0.025, release: 0.01), hold: 0.03, gain: 0.18)),
        SoundNote(patch: SynthPatch(waveform: .noise, frequency: 1, envelope: envelope(decay: 0.01, release: 0.005), hold: 0.012, cutoff: 3_000, gain: 0.1)),
    ]

    /// A bell: fundamental plus a quieter octave, ringing out.
    private static let starDing: [SoundNote] = [
        SoundNote(patch: SynthPatch(waveform: .sine, frequency: 1_568, envelope: envelope(decay: 0.6, release: 0.1), hold: 0.6, gain: 0.3)),
        SoundNote(patch: SynthPatch(waveform: .sine, frequency: 3_136, envelope: envelope(decay: 0.35), hold: 0.35, gain: 0.1)),
    ]

    /// A low, growling saw sweeping down under a rumble: the King arrives.
    private static let kingRoar: [SoundNote] = [
        SoundNote(patch: SynthPatch(waveform: .saw, frequency: 140, endFrequency: 70, sweepDuration: 0.7, envelope: Envelope(attack: 0.04, decay: 0.2, sustain: 0.7, release: 0.25), hold: 0.7, cutoff: 900, gain: 0.34)),
        SoundNote(patch: SynthPatch(waveform: .saw, frequency: 147, endFrequency: 72, sweepDuration: 0.7, envelope: Envelope(attack: 0.04, decay: 0.2, sustain: 0.7, release: 0.25), hold: 0.7, cutoff: 900, gain: 0.22)),
        SoundNote(patch: SynthPatch(waveform: .noise, frequency: 1, envelope: Envelope(attack: 0.05, decay: 0.3, sustain: 0.4, release: 0.3), hold: 0.6, cutoff: 300, gain: 0.5)),
    ]

    /// A big "ta-da-da-DAAA" a fourth above the Fever fanfare, for beating the King.
    private static let victoryFanfare: [SoundNote] =
        arpeggio([523, 659, 784, 1_047], waveform: .saw, step: 0.11, decay: 0.1, gain: 0.2, cutoff: 3_000)
        + [
            SoundNote(patch: SynthPatch(waveform: .saw, frequency: 1_047, envelope: Envelope(attack: 0.01, decay: 0.15, sustain: 0.6, release: 0.4), hold: 0.8, cutoff: 3_200, gain: 0.2), delay: 0.46),
            SoundNote(patch: SynthPatch(waveform: .triangle, frequency: 523, envelope: Envelope(attack: 0.01, decay: 0.15, sustain: 0.6, release: 0.4), hold: 0.8, cutoff: 2_000, gain: 0.22), delay: 0.46),
        ]

    /// Two bright square blips a fifth apart: the classic pickup "ka-ching".
    private static let coinClink: [SoundNote] = [
        SoundNote(patch: SynthPatch(waveform: .square, frequency: 1_976, envelope: envelope(decay: 0.05), hold: 0.05, cutoff: 6_000, gain: 0.14)),
        SoundNote(patch: SynthPatch(waveform: .square, frequency: 2_637, envelope: envelope(decay: 0.16), hold: 0.16, cutoff: 6_000, gain: 0.14), delay: 0.055),
    ]

    private static func arpeggio(
        _ frequencies: [Double],
        waveform: Waveform,
        step: TimeInterval,
        decay: TimeInterval,
        gain: Double,
        cutoff: Double? = nil
    ) -> [SoundNote] {
        frequencies.enumerated().map { index, frequency in
            SoundNote(
                patch: SynthPatch(waveform: waveform, frequency: frequency, envelope: envelope(decay: decay), hold: decay, cutoff: cutoff, gain: gain),
                delay: Double(index) * step
            )
        }
    }
}
