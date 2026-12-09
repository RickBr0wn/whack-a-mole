import Foundation
import Observation

@Observable
@MainActor
final class AppRouter {
    typealias GameViewModelFactory = (ScoreViewModel, AudioManager, AppSettings, Wallet) -> GameViewModel

    private(set) var screen: AppScreen = .loading
    private(set) var menuViewModel: MenuViewModel?
    private(set) var gameViewModel: GameViewModel?
    private(set) var settingsViewModel: SettingsViewModel?

    let loadingViewModel: LoadingViewModel
    let audioManager: AudioManager
    let scoreViewModel: ScoreViewModel
    let profileStore: ProfileStore
    let settings = AppSettings()
    let wallet = Wallet()
    /// The profile as last loaded or saved.
    private(set) var profile = Profile()

    @ObservationIgnored
    private let makeGameViewModel: GameViewModelFactory

    init(
        loadingViewModel: LoadingViewModel? = nil,
        audioManager: AudioManager? = nil,
        scoreViewModel: ScoreViewModel? = nil,
        profileStore: ProfileStore? = nil,
        makeGameViewModel: GameViewModelFactory? = nil
    ) {
        let store = profileStore ?? ProfileStore()
        self.profileStore = store
        self.loadingViewModel = loadingViewModel ?? LoadingViewModel()
        self.audioManager = audioManager ?? AudioManager(onMuteChange: { muted in
            await store.update { $0.settings.isMuted = muted }
        })
        self.scoreViewModel = scoreViewModel ?? ScoreViewModel()
        self.makeGameViewModel = makeGameViewModel ?? { scoreViewModel, audioManager, settings, wallet in
            GameViewModel(rules: .classic, scoreViewModel: scoreViewModel, audioManager: audioManager, settings: settings, wallet: wallet)
        }
    }

    /// Reads the profile while the loading bar fills, so it costs no extra time.
    func runLaunchSequence() async {
        guard screen == .loading else { return }
        let store = profileStore
        async let loaded = store.load()
        await loadingViewModel.start()
        await restore(await loaded)
        finishLoading()
    }

    func restore(_ saved: Profile) async {
        profile = saved
        scoreViewModel.restoreHighScore(saved.best(for: .classic))
        let store = profileStore
        scoreViewModel.onNewHighScore = { best in
            Task { await store.update { $0.recordBest(best, for: .classic) } }
        }
        await audioManager.restoreMuted(saved.settings.isMuted)
        settings.restore(saved.settings)
        wallet.restore(saved.coins)
        await audioManager.setVolumes(music: saved.settings.musicVolume, effects: saved.settings.effectsVolume)
        settings.onChange = { [weak self] values in self?.settingsChanged(values) }
    }

    /// Mute is owned by the menu's speaker button, so it's left out here to
    /// avoid writing back a stale value over it.
    private func settingsChanged(_ values: Profile.Settings) {
        let store = profileStore
        let audioManager = audioManager
        Task {
            await audioManager.setVolumes(music: values.musicVolume, effects: values.effectsVolume)
            await store.update {
                $0.settings.musicVolume = values.musicVolume
                $0.settings.effectsVolume = values.effectsVolume
                $0.settings.hapticsEnabled = values.hapticsEnabled
                $0.settings.reduceMotion = values.reduceMotion
            }
        }
    }

    func showSettings() {
        settingsViewModel = SettingsViewModel(settings: settings) { [weak self] in self?.resetProgress() }
    }

    func hideSettings() {
        settingsViewModel = nil
    }

    /// Wipes coins, stars, bests and stats but keeps the player's settings.
    func resetProgress() {
        scoreViewModel.resetHighScore()
        wallet.restore(0)
        let store = profileStore
        Task {
            profile = await store.update { profile in
                let kept = profile.settings
                profile = Profile()
                profile.settings = kept
            }
        }
    }

    func finishLoading() {
        guard screen == .loading else { return }
        menuViewModel = makeMenuViewModel()
        screen = .menu
    }

    private func makeMenuViewModel() -> MenuViewModel {
        MenuViewModel(audioManager: audioManager, scoreViewModel: scoreViewModel, wallet: wallet, isSoundOn: !profile.settings.isMuted)
    }

    private func recordRound(_ summary: RoundSummary, mode: GameMode) {
        wallet.deposit(summary.coinsEarned)
        Task {
            profile = await profileStore.update { $0.recordRound(summary, mode: mode) }
        }
    }

    func startGame() {
        gameViewModel?.stop()
        let viewModel = makeGameViewModel(scoreViewModel, audioManager, settings, wallet)
        let mode = viewModel.mode
        viewModel.onRoundEnded = { [weak self] summary in self?.recordRound(summary, mode: mode) }
        viewModel.start()
        show(viewModel)
    }

    func show(_ viewModel: GameViewModel) {
        gameViewModel = viewModel
        screen = .game
    }

    func returnToMenu() {
        gameViewModel?.stop()
        gameViewModel = nil
        if menuViewModel == nil {
            menuViewModel = makeMenuViewModel()
        }
        screen = .menu
    }
}

extension AppRouter {
    static var preview: AppRouter {
        let router = AppRouter(loadingViewModel: .preview, scoreViewModel: .preview)
        router.finishLoading()
        return router
    }
}
