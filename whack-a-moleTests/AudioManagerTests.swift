import XCTest
@testable import whack_a_mole

private actor MuteRecorder {
    private(set) var saved: [Bool] = []
    func record(_ muted: Bool) { saved.append(muted) }
}

final class AudioManagerTests: XCTestCase {

    func test_play_everyCue_whileMuted_doesNotCrash() async {
        let manager = AudioManager(isMuted: true)
        for cue in SoundCue.allCases {
            await manager.play(SoundRequest(cue: cue))
        }
    }

    func test_init_defaultsToNotMuted() async {
        let isMuted = await AudioManager().isMuted
        XCTAssertFalse(isMuted)
    }

    func test_setMuted_appliesAndSaves() async {
        let recorder = MuteRecorder()
        let manager = AudioManager(onMuteChange: { await recorder.record($0) })

        await manager.setMuted(true)

        let isMuted = await manager.isMuted
        let saved = await recorder.saved
        XCTAssertTrue(isMuted)
        XCTAssertEqual(saved, [true])
    }

    func test_restoreMuted_appliesWithoutSavingAgain() async {
        let recorder = MuteRecorder()
        let manager = AudioManager(onMuteChange: { await recorder.record($0) })

        await manager.restoreMuted(true)

        let isMuted = await manager.isMuted
        let saved = await recorder.saved
        XCTAssertTrue(isMuted)
        XCTAssertTrue(saved.isEmpty)
    }
}
