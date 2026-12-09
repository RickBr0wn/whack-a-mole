import Foundation

nonisolated enum Waveform: Equatable, Sendable {
    case sine
    case square
    case triangle
    case saw
    case noise

    /// One sample at `phase` (0 up to 1). Noise ignores phase and draws from `noise`.
    func value(phase: Double, noise: inout NoiseSource) -> Double {
        switch self {
        case .sine: sin(2 * .pi * phase)
        case .square: phase < 0.5 ? 1 : -1
        case .triangle: phase < 0.5 ? 4 * phase - 1 : 3 - 4 * phase
        case .saw: 2 * phase - 1
        case .noise: noise.next()
        }
    }
}

/// White noise from a tiny xorshift generator: deterministic per seed and
/// allocation-free, so it is safe on the audio thread.
nonisolated struct NoiseSource: Equatable, Sendable {
    private var state: UInt32

    init(seed: UInt32 = 0x9E37_79B9) {
        state = seed == 0 ? 1 : seed
    }

    mutating func next() -> Double {
        state ^= state << 13
        state ^= state >> 17
        state ^= state << 5
        return Double(state) / Double(UInt32.max) * 2 - 1
    }
}

/// Attack, decay, sustain, release. `hold` is how long the note is held
/// before release begins; a note released mid-attack releases from wherever
/// it had reached.
nonisolated struct Envelope: Equatable, Sendable {
    var attack: TimeInterval
    var decay: TimeInterval
    var sustain: Double
    var release: TimeInterval

    static let pluck = Envelope(attack: 0.002, decay: 0.08, sustain: 0, release: 0.02)

    func level(at time: TimeInterval, hold: TimeInterval) -> Double {
        guard time >= 0 else { return 0 }
        guard time >= hold else { return heldLevel(at: time) }
        guard release > 0 else { return 0 }
        let fade = 1 - (time - hold) / release
        return max(0, heldLevel(at: hold) * fade)
    }

    private func heldLevel(at time: TimeInterval) -> Double {
        if time < attack { return attack > 0 ? time / attack : 1 }
        let intoDecay = time - attack
        if intoDecay < decay { return 1 - (1 - sustain) * intoDecay / decay }
        return sustain
    }
}

/// Everything needed to synthesize one note.
nonisolated struct SynthPatch: Equatable, Sendable {
    var waveform: Waveform
    var frequency: Double
    /// Where an exponential pitch sweep ends up; nil holds the pitch steady.
    var endFrequency: Double? = nil
    var sweepDuration: TimeInterval = 0
    var envelope: Envelope = .pluck
    var hold: TimeInterval = 0.1
    /// Low-pass cutoff in Hz; nil leaves the sound unfiltered.
    var cutoff: Double? = nil
    var gain: Double = 0.5

    var duration: TimeInterval { hold + envelope.release }

    func frequency(at time: TimeInterval, pitch: Double = 1) -> Double {
        guard let endFrequency, sweepDuration > 0 else { return frequency * pitch }
        let progress = min(1, max(0, time / sweepDuration))
        return frequency * pow(endFrequency / frequency, progress) * pitch
    }
}

/// A one-pole low-pass: cheap, stable and smooth enough to take the fizz off
/// square waves and noise.
nonisolated struct LowPassFilter: Equatable, Sendable {
    let coefficient: Double
    private var state: Double = 0

    init(cutoff: Double, sampleRate: Double) {
        coefficient = Self.coefficient(cutoff: cutoff, sampleRate: sampleRate)
    }

    static func coefficient(cutoff: Double, sampleRate: Double) -> Double {
        guard cutoff > 0, sampleRate > 0 else { return 0 }
        return 1 - exp(-2 * .pi * cutoff / sampleRate)
    }

    mutating func process(_ input: Double) -> Double {
        state += coefficient * (input - state)
        return state
    }
}
