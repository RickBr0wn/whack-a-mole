import Foundation
import Observation

@Observable
@MainActor
final class AppRouter {
    typealias GameViewModelFactory = (ScoreViewModel, AudioManager) -> GameViewModel

    private(set) var screen: AppScreen = .loading
    private(set) var menuViewModel: MenuViewModel?
    private(set) var gameViewModel: GameViewModel?

    let loadingViewModel: LoadingViewModel
    let audioManager: AudioManager
    let scoreViewModel: ScoreViewModel
    let profileStore: ProfileStore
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
        self.makeGameViewModel = makeGameViewModel ?? { scoreViewModel, audioManager in
            GameViewModel(scoreViewModel: scoreViewModel, audioManager: audioManager, countdown: .standard)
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
    }

    func finishLoading() {
        guard screen == .loading else { return }
        menuViewModel = makeMenuViewModel()
        screen = .menu
    }

    private func makeMenuViewModel() -> MenuViewModel {
        MenuViewModel(audioManager: audioManager, scoreViewModel: scoreViewModel, isSoundOn: !profile.settings.isMuted)
    }

    private func recordRound(_ summary: RoundSummary) {
        Task {
            profile = await profileStore.update { $0.recordRound(summary, mode: .classic) }
        }
    }

    func startGame() {
        gameViewModel?.stop()
        let viewModel = makeGameViewModel(scoreViewModel, audioManager)
        viewModel.onRoundEnded = { [weak self] summary in self?.recordRound(summary) }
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
