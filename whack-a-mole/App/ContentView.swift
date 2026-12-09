import SwiftUI

struct ContentView: View {
    @State private var router: AppRouter
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion

    #if DEBUG
    private let debugOptions = DebugLaunchOptions.current
    #endif

    init(router: AppRouter? = nil) {
        #if DEBUG
        _router = State(initialValue: router ?? .launching(with: .current))
        #else
        _router = State(initialValue: router ?? AppRouter(gameCenter: GameCenterService()))
        #endif
    }

    var body: some View {
        #if DEBUG
        if debugOptions.screen == .gallery {
            DesignGalleryView()
        } else if debugOptions.screen == .characters {
            CharacterGalleryView()
        } else if debugOptions.screen == .lineup {
            CharacterLineupView()
        } else if debugOptions.screen == .icon {
            AppIconPreviewScreen(exportDirectory: debugOptions.iconExportDirectory)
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
                    MenuView(viewModel: menuViewModel, onStart: router.showStageMap, onEndless: router.startEndless, onDaily: router.startDaily, onShop: router.showShop, onAchievements: router.showAchievements, onSettings: router.showSettings)
                        .transition(.opacity)
                }
            case .stageMap:
                if let stageMapViewModel = router.stageMapViewModel {
                    StageMapView(viewModel: stageMapViewModel, onPlay: router.startStage, onBack: router.returnToMenu)
                        .transition(.opacity)
                }
            case .shop:
                if let shopViewModel = router.shopViewModel {
                    ShopView(viewModel: shopViewModel, onBack: router.closeShop)
                        .transition(.opacity)
                }
            case .achievements:
                if let achievementsViewModel = router.achievementsViewModel {
                    AchievementsView(viewModel: achievementsViewModel, onBack: router.closeAchievements)
                        .transition(.opacity)
                }
            case .game:
                if let gameViewModel = router.gameViewModel {
                    GameView(viewModel: gameViewModel, onExitToMenu: router.exitGame)
                        .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .opacity))
                }
            }
        }
        .overlay {
            if let settingsViewModel = router.settingsViewModel {
                SettingsView(viewModel: settingsViewModel, onClose: router.hideSettings)
                    .transition(.opacity)
            }
        }
        .overlay(alignment: .top) {
            if let achievement = router.achievementToasts.first {
                AchievementToastView(achievement: achievement, onDone: router.dismissAchievementToast)
                    .id(achievement)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.75), value: router.achievementToasts.first)
        .animation(.easeOut(duration: 0.15), value: router.settingsViewModel == nil)
        .animation(.easeInOut(duration: 0.35), value: router.screen)
        .onChange(of: systemReduceMotion, initial: true) { _, reduce in
            router.settings.systemReduceMotion = reduce
        }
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
