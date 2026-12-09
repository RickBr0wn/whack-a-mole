import XCTest
@testable import whack_a_mole

@MainActor
final class AppSettingsTests: XCTestCase {

    func test_changes_areReported() {
        let settings = AppSettings()
        var reported: [Profile.Settings] = []
        settings.onChange = { reported.append($0) }

        settings.values.musicVolume = 0.3

        XCTAssertEqual(reported.map(\.musicVolume), [0.3])
    }

    func test_restore_appliesWithoutReporting() {
        let settings = AppSettings()
        var reported = 0
        settings.onChange = { _ in reported += 1 }
        var saved = Profile.Settings()
        saved.hapticsEnabled = false

        settings.restore(saved)

        XCTAssertFalse(settings.hapticsEnabled)
        XCTAssertEqual(reported, 0)
        settings.values.reduceMotion = true
        XCTAssertEqual(reported, 1, "reporting resumes after a restore")
    }

    func test_reducesMotion_honoursEitherTheSwitchOrTheSystem() {
        let settings = AppSettings()
        XCTAssertFalse(settings.reducesMotion)

        settings.systemReduceMotion = true
        XCTAssertTrue(settings.reducesMotion)

        settings.systemReduceMotion = false
        settings.values.reduceMotion = true
        XCTAssertTrue(settings.reducesMotion)
    }
}

@MainActor
final class SettingsViewModelTests: XCTestCase {

    func test_volumes_writeThroughAndClamp() {
        let settings = AppSettings()
        let viewModel = SettingsViewModel(settings: settings)

        viewModel.musicVolume = 0.25
        viewModel.effectsVolume = 1.7

        XCTAssertEqual(settings.values.musicVolume, 0.25)
        XCTAssertEqual(settings.values.effectsVolume, 1)
    }

    func test_toggles_writeThrough() {
        let settings = AppSettings()
        let viewModel = SettingsViewModel(settings: settings)

        viewModel.hapticsEnabled = false
        viewModel.reduceMotion = true

        XCTAssertFalse(settings.values.hapticsEnabled)
        XCTAssertTrue(settings.values.reduceMotion)
    }

    func test_reset_needsConfirming() {
        var resets = 0
        let viewModel = SettingsViewModel(settings: AppSettings()) { resets += 1 }

        viewModel.confirmReset()
        XCTAssertEqual(resets, 0, "confirming without asking first does nothing")

        viewModel.requestReset()
        XCTAssertTrue(viewModel.isConfirmingReset)
        viewModel.confirmReset()

        XCTAssertEqual(resets, 1)
        XCTAssertFalse(viewModel.isConfirmingReset)
        XCTAssertTrue(viewModel.didReset)
    }

    func test_cancelReset_resetsNothing() {
        var resets = 0
        let viewModel = SettingsViewModel(settings: AppSettings()) { resets += 1 }

        viewModel.requestReset()
        viewModel.cancelReset()

        XCTAssertEqual(resets, 0)
        XCTAssertFalse(viewModel.isConfirmingReset)
    }

    func test_percentText() {
        XCTAssertEqual(SettingsViewModel.percentText(0.555), "56%")
        XCTAssertEqual(SettingsViewModel.percentText(1), "100%")
    }
}

final class SliderGeometryTests: XCTestCase {

    func test_dragPosition_mapsToValue_withinTheKnobsTravel() {
        XCTAssertEqual(SliderGeometry.value(atX: 20, trackWidth: 240, knobDiameter: 40), 0)
        XCTAssertEqual(SliderGeometry.value(atX: 120, trackWidth: 240, knobDiameter: 40), 0.5, accuracy: 1e-9)
        XCTAssertEqual(SliderGeometry.value(atX: 999, trackWidth: 240, knobDiameter: 40), 1)
        XCTAssertEqual(SliderGeometry.value(atX: -50, trackWidth: 240, knobDiameter: 40), 0)
    }

    func test_knobPosition_isTheInverse() {
        for value in [0.0, 0.3, 1.0] {
            let x = SliderGeometry.knobCentreX(value: value, trackWidth: 240, knobDiameter: 40)
            XCTAssertEqual(SliderGeometry.value(atX: x, trackWidth: 240, knobDiameter: 40), value, accuracy: 1e-9)
        }
    }
}

@MainActor
final class ReduceMotionGameTests: XCTestCase {

    private let spot = GridPosition(column: 1, row: 1)

    private func makeViewModel(reduceMotion: Bool) -> GameViewModel {
        var values = Profile.Settings()
        values.reduceMotion = reduceMotion
        return GameViewModel(
            scoreViewModel: ScoreViewModel(),
            audioManager: makeSilentAudioManager(),
            configuration: GameEngine.Configuration(spawnInterval: 1_000, perfectWindow: 0, accuracyBonusPerPercent: 0),
            loop: GameLoop(clock: ManualFrameClock()),
            settings: AppSettings(values: values)
        )
    }

    private func hitABomb(_ viewModel: GameViewModel) {
        viewModel.start()
        viewModel.spawnBomb(at: spot)
        viewModel.advance(by: GameConstants.bombRiseDuration + 0.01)
        viewModel.handleTap(at: spot)
    }

    func test_reduceMotion_stopsTheShake_andTheBigBursts() {
        let viewModel = makeViewModel(reduceMotion: true)

        hitABomb(viewModel)

        XCTAssertEqual(viewModel.effects.shake.trauma(at: Date.now.timeIntervalSinceReferenceDate), 0)
        XCTAssertFalse(viewModel.effectLog.effects.contains { $0.burst == .explosion })
    }

    func test_reduceMotion_keepsTheSmallHitDust() {
        let viewModel = makeViewModel(reduceMotion: true)
        viewModel.start()
        viewModel.spawnMole(at: spot)

        viewModel.handleTap(at: spot)

        XCTAssertTrue(viewModel.effectLog.effects.contains { $0.burst == .hit })
    }

    func test_normalMotion_keepsEverything() {
        let viewModel = makeViewModel(reduceMotion: false)

        hitABomb(viewModel)

        XCTAssertTrue(viewModel.effectLog.effects.contains { $0.burst == .explosion })
    }

    func test_largeBursts_areTheBigOnes() {
        XCTAssertTrue(ParticleBurst.explosion.isLarge)
        XCTAssertTrue(ParticleBurst.coins.isLarge)
        XCTAssertTrue(ParticleBurst.frost.isLarge)
        XCTAssertFalse(ParticleBurst.hit.isLarge)
        XCTAssertFalse(ParticleBurst.miss.isLarge)
    }

    func test_hapticsSwitch_silencesTheGame() {
        final class Recorder: HapticPlaying {
            var count = 0
            func play(_ feedback: HapticFeedback) { count += 1 }
        }
        let recorder = Recorder()
        var values = Profile.Settings()
        values.hapticsEnabled = false
        let viewModel = GameViewModel(
            scoreViewModel: ScoreViewModel(),
            audioManager: makeSilentAudioManager(),
            configuration: GameEngine.Configuration(spawnInterval: 1_000),
            loop: GameLoop(clock: ManualFrameClock()),
            hapticPlayer: recorder,
            settings: AppSettings(values: values)
        )
        viewModel.start()
        viewModel.spawnMole(at: spot)

        viewModel.handleTap(at: spot)

        XCTAssertEqual(recorder.count, 0)
    }
}

@MainActor
final class RouterSettingsTests: XCTestCase {

    func test_resetProgress_wipesProgress_butKeepsSettings() async throws {
        let (store, directory) = makeTemporaryProfileStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        await store.update {
            $0.coins = 400
            $0.recordBest(9_000, for: .classic)
            $0.settings.musicVolume = 0.2
        }
        let router = AppRouter(
            loadingViewModel: LoadingViewModel(duration: 0.05, tickInterval: 0.01),
            audioManager: makeSilentAudioManager(),
            scoreViewModel: ScoreViewModel(),
            profileStore: store
        )
        await router.runLaunchSequence()
        XCTAssertEqual(router.scoreViewModel.highScore, 9_000)

        router.resetProgress()

        XCTAssertEqual(router.scoreViewModel.highScore, 0)
        for _ in 0..<50 where await store.load().coins != 0 {
            try await Task.sleep(for: .milliseconds(10))
        }
        let profile = await store.load()
        XCTAssertEqual(profile.coins, 0)
        XCTAssertEqual(profile.best(for: .classic), 0)
        XCTAssertEqual(profile.settings.musicVolume, 0.2)
    }

    func test_settingsChanges_areSaved() async throws {
        let (store, directory) = makeTemporaryProfileStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        let router = AppRouter(
            loadingViewModel: LoadingViewModel(duration: 0.05, tickInterval: 0.01),
            audioManager: makeSilentAudioManager(),
            scoreViewModel: ScoreViewModel(),
            profileStore: store
        )
        await router.runLaunchSequence()

        router.settings.values.effectsVolume = 0.4

        for _ in 0..<50 where await store.load().settings.effectsVolume == 1 {
            try await Task.sleep(for: .milliseconds(10))
        }
        let saved = await store.load().settings.effectsVolume
        XCTAssertEqual(saved, 0.4)
    }

    func test_showAndHideSettings() {
        let router = AppRouter(audioManager: makeSilentAudioManager(), profileStore: makeTemporaryProfileStore().0)

        router.showSettings()
        XCTAssertNotNil(router.settingsViewModel)

        router.hideSettings()
        XCTAssertNil(router.settingsViewModel)
    }
}
