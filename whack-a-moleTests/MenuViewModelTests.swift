import XCTest
@testable import whack_a_mole

private actor MuteRecorder {
    private(set) var saved: [Bool] = []
    func record(_ muted: Bool) { saved.append(muted) }
}

@MainActor
final class MenuViewModelTests: XCTestCase {

    func test_init_defaultsToSoundOn() {
        let viewModel = MenuViewModel(audioManager: AudioManager(), scoreViewModel: ScoreViewModel())

        XCTAssertTrue(viewModel.isSoundOn)
    }

    func test_init_reflectsTheSavedSoundSetting() {
        let viewModel = MenuViewModel(audioManager: AudioManager(), scoreViewModel: ScoreViewModel(), isSoundOn: false)

        XCTAssertFalse(viewModel.isSoundOn)
    }

    func test_init_reflectsHighScore_fromScoreViewModel() {
        let viewModel = MenuViewModel(audioManager: AudioManager(), scoreViewModel: ScoreViewModel(score: ScoreModel(highScore: 650)))

        XCTAssertEqual(viewModel.highScore, 650)
    }

    func test_toggleSound_flipsIsSoundOn() async {
        let viewModel = MenuViewModel(audioManager: AudioManager(), scoreViewModel: ScoreViewModel())

        await viewModel.toggleSound()

        XCTAssertFalse(viewModel.isSoundOn)
    }

    func test_toggleSound_mutesTheAudio_andSavesTheChoice() async {
        let recorder = MuteRecorder()
        let audioManager = AudioManager(onMuteChange: { await recorder.record($0) })
        let viewModel = MenuViewModel(audioManager: audioManager, scoreViewModel: ScoreViewModel())

        await viewModel.toggleSound()

        let isMuted = await audioManager.isMuted
        let saved = await recorder.saved
        XCTAssertTrue(isMuted)
        XCTAssertEqual(saved, [true])
    }

    func test_toggleSound_twice_unmutes() async {
        let recorder = MuteRecorder()
        let audioManager = AudioManager(onMuteChange: { await recorder.record($0) })
        let viewModel = MenuViewModel(audioManager: audioManager, scoreViewModel: ScoreViewModel())

        await viewModel.toggleSound()
        await viewModel.toggleSound()

        let isMuted = await audioManager.isMuted
        let saved = await recorder.saved
        XCTAssertTrue(viewModel.isSoundOn)
        XCTAssertFalse(isMuted)
        XCTAssertEqual(saved, [true, false])
    }
}
