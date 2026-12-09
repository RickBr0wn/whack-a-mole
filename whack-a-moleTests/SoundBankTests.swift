import XCTest
@testable import whack_a_mole

final class SoundBankTests: XCTestCase {

    func test_everyCue_hasAtLeastOneNote() {
        for cue in SoundCue.allCases {
            XCTAssertFalse(SoundBank.notes(for: cue).isEmpty, "\(cue)")
        }
    }

    func test_everyNote_isAudible_andSafelyScaled() {
        for cue in SoundCue.allCases {
            for note in SoundBank.notes(for: cue) {
                XCTAssertGreaterThan(note.patch.gain, 0, "\(cue)")
                XCTAssertLessThanOrEqual(note.patch.gain, 1, "\(cue)")
                XCTAssertGreaterThanOrEqual(note.delay, 0, "\(cue)")
                XCTAssertGreaterThan(note.patch.duration, 0, "\(cue)")
            }
        }
    }

    func test_gameplaySounds_areShort_soTheyNeverPileUp() {
        let quick: [SoundCue] = [.hit, .miss, .buttonClick, .perfect]
        for cue in quick {
            let end = SoundBank.notes(for: cue).map { $0.delay + $0.patch.duration }.max() ?? 0
            XCTAssertLessThanOrEqual(end, 0.2, "\(cue)")
        }
    }

    func test_noCue_needsMoreVoicesThanTheMixerHas() {
        for cue in SoundCue.allCases {
            XCTAssertLessThanOrEqual(SoundBank.notes(for: cue).count, SynthMixer.maxVoices / 3, "\(cue)")
        }
    }

    func test_jingles_playTheirNotesInOrder() {
        for cue in [SoundCue.goldenChime, .feverFanfare, .roundOver] {
            let delays = SoundBank.notes(for: cue).map(\.delay)
            XCTAssertEqual(delays, delays.sorted(), "\(cue)")
            XCTAssertGreaterThan(Set(delays).count, 2, "\(cue)")
        }
    }

    func test_onlyPercussiveSounds_varyInPitch() {
        XCTAssertTrue(SoundCue.hit.variesPitch)
        XCTAssertTrue(SoundCue.bombBlast.variesPitch)
        XCTAssertFalse(SoundCue.goldenChime.variesPitch)
        XCTAssertFalse(SoundCue.starDing.variesPitch)
    }

    func test_pitchJitter_staysWithinSixPercent() {
        XCTAssertEqual(PitchJitter.pitch(base: 1, roll: 0), 0.94, accuracy: 1e-9)
        XCTAssertEqual(PitchJitter.pitch(base: 1, roll: 0.5), 1, accuracy: 1e-9)
        XCTAssertEqual(PitchJitter.pitch(base: 2, roll: 1), 2.12, accuracy: 1e-9)
    }

    func test_starDings_riseAsAMajorChord() {
        XCTAssertEqual(ResultsTimeline.starDingPitch(star: 1), 1)
        XCTAssertEqual(ResultsTimeline.starDingPitch(star: 2), pow(2, 4.0 / 12), accuracy: 1e-9)
        XCTAssertEqual(ResultsTimeline.starDingPitch(star: 3), pow(2, 7.0 / 12), accuracy: 1e-9)
    }
}
