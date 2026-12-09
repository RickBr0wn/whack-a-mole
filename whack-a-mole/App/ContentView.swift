import SwiftUI

struct ContentView: View {
    @State private var router: AppRouter

    #if DEBUG
    private let debugOptions = DebugLaunchOptions.current
    #endif

    init(router: AppRouter? = nil) {
        #if DEBUG
        _router = State(initialValue: router ?? .launching(with: .current))
        #else
        _router = State(initialValue: router ?? AppRouter())
        #endif
    }

    var body: some View {
        #if DEBUG
        if debugOptions.screen == .gallery {
            DesignGalleryView()
        } else if debugOptions.screen == .characters {
            CharacterGalleryView()
        } else {
            screens
        }
        #else
        screens
        #endif
    }

    private var screens: some View {
        let audioManager = router.audioManager
        return ZStack {
            switch router.screen {
            case .loading:
                LoadingView(viewModel: router.loadingViewModel)
                    .transition(.opacity)
                    .task { await launch() }
            case .menu:
                if let menuViewModel = router.menuViewModel {
                    MenuView(viewModel: menuViewModel, onStart: router.startGame)
                        .transition(.opacity)
                }
            case .game:
                if let gameViewModel = router.gameViewModel {
                    GameView(viewModel: gameViewModel, onExitToMenu: router.returnToMenu)
                        .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .opacity))
                }
            }
        }
        .animation(.easeInOut(duration: 0.35), value: router.screen)
        .environment(\.playSound, SoundEffect { request in
            Task { await audioManager.play(request) }
        })
    }

    private func launch() async {
        #if DEBUG
        if debugOptions.holdsOnLoading { return }
        await router.runLaunchSequence()
        router.applyDebugScreen(debugOptions.screen)
        #else
        await router.runLaunchSequence()
        #endif
    }
}

#Preview {
    ContentView(router: .preview)
}
