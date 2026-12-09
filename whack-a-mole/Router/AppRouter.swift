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

    @ObservationIgnored
    private let makeGameViewModel: GameViewModelFactory

    init(
        loadingViewModel: LoadingViewModel? = nil,
        audioManager: AudioManager? = nil,
        scoreViewModel: ScoreViewModel? = nil,
        makeGameViewModel: GameViewModelFactory? = nil
    ) {
        self.loadingViewModel = loadingViewModel ?? LoadingViewModel()
        self.audioManager = audioManager ?? AudioManager()
        self.scoreViewModel = scoreViewModel ?? ScoreViewModel()
        self.makeGameViewModel = makeGameViewModel ?? { scoreViewModel, audioManager in
            GameViewModel(scoreViewModel: scoreViewModel, audioManager: audioManager, countdown: .standard)
        }
    }

    func runLaunchSequence() async {
        guard screen == .loading else { return }
        await loadingViewModel.start()
        finishLoading()
    }

    func finishLoading() {
        guard screen == .loading else { return }
        menuViewModel = MenuViewModel(audioManager: audioManager, scoreViewModel: scoreViewModel)
        screen = .menu
    }

    func startGame() {
        gameViewModel?.stop()
        let viewModel = makeGameViewModel(scoreViewModel, audioManager)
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
            menuViewModel = MenuViewModel(audioManager: audioManager, scoreViewModel: scoreViewModel)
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
