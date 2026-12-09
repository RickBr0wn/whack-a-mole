import Foundation

/// One sounding note: a patch rendered sample by sample.
nonisolated struct SynthVoice: Equatable, Sendable {
    let patch: SynthPatch
    let pitch: Double
    private(set) var time: TimeInterval
    private var phase: Double = 0
    private var filter: LowPassFilter?
    private var noise: NoiseSource

    init(patch: SynthPatch, pitch: Double = 1, delay: TimeInterval = 0, sampleRate: Double, seed: UInt32 = 0x9E37_79B9) {
        self.patch = patch
        self.pitch = pitch
        self.time = -delay
        self.filter = patch.cutoff.map { LowPassFilter(cutoff: $0 * pitch, sampleRate: sampleRate) }
        self.noise = NoiseSource(seed: seed)
    }

    var isFinished: Bool { time >= patch.duration }

    mutating func nextSample(sampleRate: Double) -> Double {
        defer { time += 1 / sampleRate }
        guard time >= 0, !isFinished else { return 0 }
        let raw = patch.waveform.value(phase: phase, noise: &noise)
        phase += patch.frequency(at: time, pitch: pitch) / sampleRate
        phase -= phase.rounded(.down)
        let shaped = filter?.process(raw) ?? raw
        return shaped * patch.envelope.level(at: time, hold: patch.hold) * patch.gain
    }
}

/// Every voice currently sounding, mixed down to one channel. Lives behind a
/// lock shared by the synth actor (which triggers notes) and the audio thread
/// (which renders them).
nonisolated struct SynthMixer: Sendable {
    static let maxVoices = 32

    private(set) var voices: [SynthVoice] = []
    var masterGain: Double = 0.8
    var sequencer = MusicSequencer()
    private var noiseSeed: UInt32 = 1

    init() {
        voices.reserveCapacity(Self.maxVoices)
    }

    /// Starts a note. When every voice is busy, the oldest is cut to make room:
    /// on a busy board the newest hit matters most.
    mutating func trigger(_ patch: SynthPatch, pitch: Double = 1, delay: TimeInterval = 0, sampleRate: Double) {
        if voices.count >= Self.maxVoices {
            voices.removeFirst()
        }
        noiseSeed = noiseSeed &* 1_664_525 &+ 1_013_904_223
        voices.append(SynthVoice(patch: patch, pitch: pitch, delay: delay, sampleRate: sampleRate, seed: noiseSeed))
    }

    mutating func render(frames: Int, sampleRate: Double, into buffer: UnsafeMutablePointer<Float>) {
        var band = sequencer
        band.advance(by: Double(frames) / sampleRate) { patch, offset in
            trigger(patch, delay: offset, sampleRate: sampleRate)
        }
        sequencer = band
        for frame in 0..<frames {
            var sum = 0.0
            for index in voices.indices {
                sum += voices[index].nextSample(sampleRate: sampleRate)
            }
            buffer[frame] = Float(Self.softClip(sum * masterGain))
        }
        voices.removeAll { $0.isFinished }
    }

    /// Gentle saturation so a pile-up of loud voices squashes rather than clips.
    static func softClip(_ sample: Double) -> Double {
        tanh(sample)
    }
}
