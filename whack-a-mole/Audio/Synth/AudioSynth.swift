import AVFoundation
import os

/// Plays `SynthPatch`es through a single `AVAudioSourceNode`. Notes are
/// synthesized live on the audio thread, so there are no sound files.
actor AudioSynth {
    private static let fallbackSampleRate = 44_100.0

    private let engine = AVAudioEngine()
    private let mixer = OSAllocatedUnfairLock(initialState: SynthMixer())
    private var sampleRate = fallbackSampleRate
    private var isConfigured = false

    /// Uses the `.ambient` session so the game mixes with the player's own
    /// music and respects the silent switch.
    func start() throws {
        guard !isConfigured else { return try resumeIfNeeded() }
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.ambient, mode: .default)
        try session.setActive(true)

        let hardwareRate = engine.outputNode.outputFormat(forBus: 0).sampleRate
        sampleRate = hardwareRate > 0 ? hardwareRate : Self.fallbackSampleRate
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }

        let node = Self.makeSourceNode(format: format, mixer: mixer, sampleRate: sampleRate)
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        engine.prepare()
        try engine.start()
        isConfigured = true
    }

    func play(_ patch: SynthPatch, pitch: Double = 1, delay: TimeInterval = 0) {
        guard isConfigured else { return }
        try? resumeIfNeeded()
        let rate = sampleRate
        mixer.withLock { $0.trigger(patch, pitch: pitch, delay: delay, sampleRate: rate) }
    }

    func setMusicVolume(_ volume: Double) {
        mixer.withLock { $0.sequencer.volume = min(1, max(0, volume)) }
    }

    func setMusic(_ state: MusicState) {
        mixer.withLock { $0.sequencer.apply(state) }
    }

    func setVolume(_ volume: Double) {
        mixer.withLock { $0.masterGain = min(1, max(0, volume)) }
    }

    /// Route changes (headphones, calls) stop the engine; restart it lazily.
    private func resumeIfNeeded() throws {
        if !engine.isRunning { try engine.start() }
    }

    private nonisolated static func makeSourceNode(
        format: AVAudioFormat,
        mixer: OSAllocatedUnfairLock<SynthMixer>,
        sampleRate: Double
    ) -> AVAudioSourceNode {
        AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList in
            let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
            guard let first = buffers.first?.mData?.assumingMemoryBound(to: Float.self) else { return noErr }
            let frames = Int(frameCount)
            mixer.withLockUnchecked { $0.render(frames: frames, sampleRate: sampleRate, into: first) }
            for buffer in buffers.dropFirst() {
                buffer.mData?.copyMemory(from: first, byteCount: frames * MemoryLayout<Float>.size)
            }
            return noErr
        }
    }
}
