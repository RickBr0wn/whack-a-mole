import XCTest
@testable import whack_a_mole

private actor MuteRecorder {
    private(set) var saved: [Bool] = []
    func record(_ muted: Bool) { saved.append(muted) }
}

@MainActor
final class MenuViewModelTests: XCTestCase {

    func test_init_defaultsToSoundOn() {
        let viewModel = MenuViewModel(audioManager: AudioManager())

        XCTAssertTrue(viewModel.isSoundOn)
    }

    func test_init_reflectsTheSavedSoundSetting() {
        let viewModel = MenuViewModel(audioManager: AudioManager(), isSoundOn: false)

        XCTAssertFalse(viewModel.isSoundOn)
    }

    func test_eachModeShows_itsOwnBest() {
        let bests: [GameMode: Int] = [.classic: 650, .endless: 12_400]
        let viewModel = MenuViewModel(audioManager: AudioManager(), best: { bests[$0] ?? 0 })

        XCTAssertEqual(viewModel.bestText(for: .classic), "BEST 650")
        XCTAssertEqual(viewModel.bestText(for: .endless), "BEST 12,400")
    }

    func test_toggleSound_flipsIsSoundOn() async {
        let viewModel = MenuViewModel(audioManager: AudioManager())

        await viewModel.toggleSound()

        XCTAssertFalse(viewModel.isSoundOn)
    }

    func test_toggleSound_mutesTheAudio_andSavesTheChoice() async {
        let recorder = MuteRecorder()
        let audioManager = AudioManager(onMuteChange: { await recorder.record($0) })
        let viewModel = MenuViewModel(audioManager: audioManager)

        await viewModel.toggleSound()

        let isMuted = await audioManager.isMuted
        let saved = await recorder.saved
        XCTAssertTrue(isMuted)
        XCTAssertEqual(saved, [true])
    }

    func test_toggleSound_twice_unmutes() async {
        let recorder = MuteRecorder()
        let audioManager = AudioManager(onMuteChange: { await recorder.record($0) })
        let viewModel = MenuViewModel(audioManager: audioManager)

        await viewModel.toggleSound()
        await viewModel.toggleSound()

        let isMuted = await audioManager.isMuted
        let saved = await recorder.saved
        XCTAssertTrue(viewModel.isSoundOn)
        XCTAssertFalse(isMuted)
        XCTAssertEqual(saved, [true, false])
    }
}
