import XCTest
@testable import whack_a_mole

final class EnvelopeTests: XCTestCase {

    private let envelope = Envelope(attack: 0.1, decay: 0.1, sustain: 0.5, release: 0.2)

    func test_attack_rampsFromSilenceToFull() {
        XCTAssertEqual(envelope.level(at: 0, hold: 1), 0)
        XCTAssertEqual(envelope.level(at: 0.05, hold: 1), 0.5, accuracy: 1e-9)
        XCTAssertEqual(envelope.level(at: 0.1, hold: 1), 1, accuracy: 1e-9)
    }

    func test_decay_fallsToSustain_andHoldsThere() {
        XCTAssertEqual(envelope.level(at: 0.15, hold: 1), 0.75, accuracy: 1e-9)
        XCTAssertEqual(envelope.level(at: 0.5, hold: 1), 0.5, accuracy: 1e-9)
    }

    func test_release_fadesFromSustainToSilence() {
        XCTAssertEqual(envelope.level(at: 1.1, hold: 1), 0.25, accuracy: 1e-9)
        XCTAssertEqual(envelope.level(at: 1.2, hold: 1), 0, accuracy: 1e-9)
        XCTAssertEqual(envelope.level(at: 5, hold: 1), 0)
    }

    func test_noteReleasedMidAttack_releasesFromWhereItReached() {
        XCTAssertEqual(envelope.level(at: 0.05, hold: 0.05), 0.5, accuracy: 1e-9)
        XCTAssertEqual(envelope.level(at: 0.15, hold: 0.05), 0.25, accuracy: 1e-9)
    }

    func test_beforeTheNoteStarts_isSilent() {
        XCTAssertEqual(envelope.level(at: -0.1, hold: 1), 0)
    }
}

final class SynthPatchTests: XCTestCase {

    func test_sweep_isExponential_soItsMidpointIsTheGeometricMean() {
        let patch = SynthPatch(waveform: .sine, frequency: 200, endFrequency: 800, sweepDuration: 1)

        XCTAssertEqual(patch.frequency(at: 0), 200, accuracy: 1e-9)
        XCTAssertEqual(patch.frequency(at: 0.5), 400, accuracy: 1e-9)
        XCTAssertEqual(patch.frequency(at: 1), 800, accuracy: 1e-9)
        XCTAssertEqual(patch.frequency(at: 9), 800, accuracy: 1e-9)
    }

    func test_pitch_scalesTheWholeSweep() {
        let patch = SynthPatch(waveform: .sine, frequency: 200, endFrequency: 800, sweepDuration: 1)

        XCTAssertEqual(patch.frequency(at: 0.5, pitch: 1.5), 600, accuracy: 1e-9)
    }

    func test_noSweep_holdsPitch() {
        let patch = SynthPatch(waveform: .square, frequency: 440)
        XCTAssertEqual(patch.frequency(at: 3), 440)
    }

    func test_duration_isHoldPlusRelease() {
        let patch = SynthPatch(waveform: .sine, frequency: 440, envelope: Envelope(attack: 0, decay: 0, sustain: 1, release: 0.3), hold: 0.2)
        XCTAssertEqual(patch.duration, 0.5, accuracy: 1e-9)
    }
}

final class WaveformTests: XCTestCase {

    private var noise = NoiseSource()

    func test_shapes_atKeyPhases() {
        XCTAssertEqual(Waveform.sine.value(phase: 0.25, noise: &noise), 1, accuracy: 1e-9)
        XCTAssertEqual(Waveform.square.value(phase: 0.1, noise: &noise), 1)
        XCTAssertEqual(Waveform.square.value(phase: 0.6, noise: &noise), -1)
        XCTAssertEqual(Waveform.triangle.value(phase: 0, noise: &noise), -1)
        XCTAssertEqual(Waveform.triangle.value(phase: 0.5, noise: &noise), 1, accuracy: 1e-9)
        XCTAssertEqual(Waveform.saw.value(phase: 0.75, noise: &noise), 0.5, accuracy: 1e-9)
    }

    func test_noise_staysInRange_andVaries() {
        let samples = (0..<1_000).map { _ in Waveform.noise.value(phase: 0, noise: &noise) }
        XCTAssertTrue(samples.allSatisfy { (-1...1).contains($0) })
        XCTAssertGreaterThan(Set(samples).count, 900)
    }

    func test_noise_isDeterministicPerSeed() {
        var first = NoiseSource(seed: 7)
        var second = NoiseSource(seed: 7)
        XCTAssertEqual(first.next(), second.next())
    }
}

final class LowPassFilterTests: XCTestCase {

    func test_coefficient_risesWithCutoff_andStaysBelowOne() {
        let low = LowPassFilter.coefficient(cutoff: 200, sampleRate: 44_100)
        let high = LowPassFilter.coefficient(cutoff: 8_000, sampleRate: 44_100)
        XCTAssertGreaterThan(low, 0)
        XCTAssertLessThan(low, high)
        XCTAssertLessThan(high, 1)
    }

    func test_stepInput_settlesAtTheInputLevel() {
        var filter = LowPassFilter(cutoff: 1_000, sampleRate: 44_100)
        var output = 0.0
        for _ in 0..<2_000 { output = filter.process(1) }
        XCTAssertEqual(output, 1, accuracy: 1e-6)
    }

    func test_firstSample_isSmoothed_notPassedStraightThrough() {
        var filter = LowPassFilter(cutoff: 500, sampleRate: 44_100)
        XCTAssertLessThan(filter.process(1), 0.2)
    }
}

final class SynthMixerTests: XCTestCase {

    private let sampleRate = 1_000.0
    private let blip = SynthPatch(waveform: .square, frequency: 100, envelope: Envelope(attack: 0, decay: 0, sustain: 1, release: 0), hold: 0.05, gain: 0.5)

    private func render(_ mixer: inout SynthMixer, frames: Int) -> [Float] {
        var buffer = [Float](repeating: 0, count: frames)
        buffer.withUnsafeMutableBufferPointer { mixer.render(frames: frames, sampleRate: sampleRate, into: $0.baseAddress!) }
        return buffer
    }

    func test_voice_soundsForItsDuration_thenIsRemoved() {
        var mixer = SynthMixer()
        mixer.trigger(blip, sampleRate: sampleRate)

        let first = render(&mixer, frames: 40)
        XCTAssertTrue(first.contains { $0 != 0 })
        XCTAssertEqual(mixer.voices.count, 1)

        _ = render(&mixer, frames: 20)
        XCTAssertTrue(mixer.voices.isEmpty)
    }

    func test_delayedVoice_isSilentUntilItsStart() {
        var mixer = SynthMixer()
        mixer.trigger(blip, delay: 0.03, sampleRate: sampleRate)

        let output = render(&mixer, frames: 40)

        XCTAssertTrue(output.prefix(30).allSatisfy { $0 == 0 })
        XCTAssertTrue(output.suffix(10).contains { $0 != 0 })
    }

    func test_whenFull_theOldestVoiceIsStolen() {
        var mixer = SynthMixer()
        let marker = SynthPatch(waveform: .sine, frequency: 999)
        mixer.trigger(marker, sampleRate: sampleRate)
        for _ in 0..<SynthMixer.maxVoices {
            mixer.trigger(blip, sampleRate: sampleRate)
        }

        XCTAssertEqual(mixer.voices.count, SynthMixer.maxVoices)
        XCTAssertFalse(mixer.voices.contains { $0.patch == marker })
    }

    func test_manyLoudVoices_neverClip() {
        var mixer = SynthMixer()
        mixer.masterGain = 1
        let loud = SynthPatch(waveform: .square, frequency: 100, envelope: Envelope(attack: 0, decay: 0, sustain: 1, release: 0), hold: 1, gain: 1)
        for _ in 0..<SynthMixer.maxVoices {
            mixer.trigger(loud, sampleRate: sampleRate)
        }

        let output = render(&mixer, frames: 100)

        XCTAssertTrue(output.allSatisfy { abs($0) <= 1 })
    }

    func test_softClip_isNearlyLinearForQuietSignals() {
        XCTAssertEqual(SynthMixer.softClip(0.05), 0.05, accuracy: 1e-3)
        XCTAssertLessThan(SynthMixer.softClip(10), 1)
    }

    func test_squareAtTheRightPitch_flipsSignTwicePerCycle() {
        var mixer = SynthMixer()
        let tone = SynthPatch(waveform: .square, frequency: 100, envelope: Envelope(attack: 0, decay: 0, sustain: 1, release: 0), hold: 1, gain: 0.5)
        mixer.trigger(tone, sampleRate: sampleRate)

        let output = render(&mixer, frames: 100)
        let flips = zip(output, output.dropFirst()).filter { ($0 > 0) != ($1 > 0) }.count

        XCTAssertEqual(flips, 19, accuracy: 1, "100 Hz over 0.1s is 10 cycles, so about 20 sign changes")
    }
}
