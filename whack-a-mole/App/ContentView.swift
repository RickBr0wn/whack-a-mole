import SwiftUI

struct ContentView: View {
    @State private var loadingViewModel = LoadingViewModel()
    @State private var screen: AppScreen = .loading

    @State private var audioManager = AudioManager()
    @State private var scoreViewModel = ScoreViewModel()
    @State private var menuViewModel: MenuViewModel?
    @State private var gameViewModel: GameViewModel?

    var body: some View {
        switch screen {
        case .loading:
            LoadingView(viewModel: loadingViewModel)
                .task {
                    #if DEBUG
                    let debugOptions = DebugLaunchOptions.current
                    if debugOptions.holdsOnLoading { return }
                    #endif
                    await loadingViewModel.start()
                    menuViewModel = MenuViewModel(audioManager: audioManager, scoreViewModel: scoreViewModel)
                    screen = .menu
                    #if DEBUG
                    applyDebugScreen(debugOptions.screen)
                    #endif
                }
        case .menu:
            if let menuViewModel {
                MenuView(viewModel: menuViewModel, onStart: startGame)
            }
        case .game:
            if let gameViewModel {
                GameView(viewModel: gameViewModel) {
                    screen = .menu
                }
            }
        }
    }

    private func startGame() {
        #if DEBUG
        let debugOptions = DebugLaunchOptions.current
        let viewModel = GameViewModel(
            scoreViewModel: debugOptions.autoplay ? DebugSampleState.isolatedScoreViewModel() : scoreViewModel,
            audioManager: audioManager,
            generator: debugOptions.generator,
            autoplay: debugOptions.autoplayBot
        )
        #else
        let viewModel = GameViewModel(scoreViewModel: scoreViewModel, audioManager: audioManager)
        #endif
        viewModel.start()
        gameViewModel = viewModel
        screen = .game
    }

    #if DEBUG
    private func applyDebugScreen(_ debugScreen: DebugScreen?) {
        switch debugScreen {
        case .game:
            startGame()
        case .gameover:
            gameViewModel = DebugSampleState.gameOverViewModel(audioManager: audioManager)
            screen = .game
        case .loading, .menu, nil:
            break
        }
    }
    #endif
}

#Preview {
    ContentView()
}
