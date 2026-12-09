#if DEBUG
import Foundation

enum DebugScreen: String, CaseIterable, Sendable {
    case loading
    case menu
    case game
    case gameover
    case paused
    case results
    case settings
    case stages
    case wideboard
    case boss
    case endless
    case daily
    case shop
    case achievements
    case gallery
    case characters
    case lineup
    case icon
}

struct DebugLaunchOptions: Equatable, Sendable {
    static let screenKey = "DEBUG_SCREEN"
    static let autoplayKey = "DEBUG_AUTOPLAY"
    static let seedKey = "DEBUG_SEED"
    static let iconExportKey = "DEBUG_ICON_EXPORT"

    let screen: DebugScreen?
    let autoplay: Bool
    let autoplaySkill: AutoplayBot.Skill
    let seed: UInt64?
    let iconExportDirectory: URL?

    init(environment: [String: String]) {
        let rawScreen = environment[Self.screenKey]?.trimmingCharacters(in: .whitespaces).lowercased()
        self.screen = rawScreen.flatMap(DebugScreen.init(rawValue:))
        self.iconExportDirectory = environment[Self.iconExportKey].map { URL(filePath: $0, directoryHint: .isDirectory) }
        let rawAutoplay = environment[Self.autoplayKey]?.trimmingCharacters(in: .whitespaces).lowercased()
        self.autoplay = ["1", "true", "yes", "expert"].contains(rawAutoplay ?? "")
        self.autoplaySkill = rawAutoplay == "expert" ? .expert : .human
        self.seed = environment[Self.seedKey].flatMap { UInt64($0.trimmingCharacters(in: .whitespaces)) }
    }

    var generator: SeededGenerator {
        seed.map(SeededGenerator.init(seed:)) ?? .randomlySeeded()
    }

    var autoplayBot: AutoplayBot? {
        guard autoplay else { return nil }
        return AutoplayBot(skill: autoplaySkill, generator: SeededGenerator(seed: (seed ?? 0) &+ 1))
    }

    static var current: DebugLaunchOptions {
        DebugLaunchOptions(environment: ProcessInfo.processInfo.environment)
    }

    var holdsOnLoading: Bool { screen == .loading }
    var showsGallery: Bool { screen == .gallery || screen == .characters || screen == .lineup || screen == .icon }
}

@MainActor
extension AppRouter {
    static func launching(with options: DebugLaunchOptions) -> AppRouter {
        AppRouter(profileStore: options.autoplay ? DebugSampleState.scratchProfileStore() : nil) { rules, scoreViewModel, audioManager, settings, wallet in
            GameViewModel(
                scoreViewModel: options.autoplay ? DebugSampleState.isolatedScoreViewModel() : scoreViewModel,
                audioManager: audioManager,
                configuration: rules.configuration,
                generator: options.seed.map(SeededGenerator.init(seed:)) ?? rules.makeGenerator(),
                autoplay: options.autoplayBot,
                countdown: .standard,
                settings: settings,
                wallet: wallet,
                mode: rules.mode,
                thresholds: rules.thresholds,
                stage: rules.stage
            )
        }
    }

    func applyDebugScreen(_ debugScreen: DebugScreen?) {
        switch debugScreen {
        case .game:
            startGame()
        case .gameover:
            show(DebugSampleState.gameOverViewModel(audioManager: audioManager))
        case .paused:
            show(DebugSampleState.pausedViewModel(audioManager: audioManager))
        case .settings:
            showSettings()
        case .stages:
            restoreDebugStageProgress()
            showStageMap()
        case .wideboard:
            restoreDebugStageProgress()
            startStage(ClassicStage.wideBoardFromStage)
        case .endless:
            start(.endless)
        case .daily:
            startDaily()
        case .shop:
            restoreDebugShop()
            showShop()
        case .achievements:
            restoreDebugAchievements()
            showAchievements()
        case .boss:
            restoreDebugStageProgress()
            startStage(5)
            gameViewModel?.skipToBoss()
        case .results:
            show(DebugSampleState.resultsViewModel(audioManager: audioManager))
        case .loading, .menu, .gallery, .characters, .lineup, .icon, nil:
            break
        }
    }
}

@MainActor
enum DebugSampleState {
    /// A score that is never saved, so sample screens can't touch the real best.
    static func isolatedScoreViewModel(highScore: Int = 4_100) -> ScoreViewModel {
        ScoreViewModel(score: ScoreModel(highScore: highScore))
    }

    /// A throwaway profile, so autoplay rounds never count toward the real one.
    static func scratchProfileStore() -> ProfileStore {
        let directory = FileManager.default.temporaryDirectory.appending(path: "DebugProfile-\(UUID().uuidString)")
        return ProfileStore(directory: directory, legacyDefaults: UserDefaults(suiteName: "DebugSampleState") ?? .standard)
    }

    /// Mid-round with a ×3 combo going and a couple of moles up, then paused.
    static func pausedViewModel(audioManager: AudioManager) -> GameViewModel {
        let viewModel = GameViewModel.makeSample(scoreViewModel: isolatedScoreViewModel(), audioManager: audioManager, hits: 12)
        viewModel.spawnMole(at: GridPosition(column: 0, row: 1))
        viewModel.spawnMole(at: GridPosition(column: 2, row: 2), variant: .golden)
        viewModel.pause()
        return viewModel
    }

    /// A finished round showing the strong, new-best results from `ResultsViewModel.preview`.
    static func resultsViewModel(audioManager: AudioManager) -> GameViewModel {
        let viewModel = gameOverViewModel(audioManager: audioManager)
        viewModel.showResults(ResultsViewModel(summary: ResultsViewModel.preview.summary, walletBefore: 1_180))
        return viewModel
    }

    static func gameOverViewModel(audioManager: AudioManager) -> GameViewModel {
        let scoreViewModel = isolatedScoreViewModel()
        return GameViewModel.makeGameOverSample(scoreViewModel: scoreViewModel, audioManager: audioManager, hits: 6)
    }
}
#endif
