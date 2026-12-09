#if DEBUG
import Foundation

enum DebugScreen: String, CaseIterable, Sendable {
    case loading
    case menu
    case game
    case gameover
}

struct DebugLaunchOptions: Equatable, Sendable {
    static let screenKey = "DEBUG_SCREEN"

    let screen: DebugScreen?

    init(environment: [String: String]) {
        let rawScreen = environment[Self.screenKey]?.trimmingCharacters(in: .whitespaces).lowercased()
        self.screen = rawScreen.flatMap(DebugScreen.init(rawValue:))
    }

    static var current: DebugLaunchOptions {
        DebugLaunchOptions(environment: ProcessInfo.processInfo.environment)
    }

    var holdsOnLoading: Bool { screen == .loading }
}

@MainActor
enum DebugSampleState {
    private static let sampleDefaultsSuite = "DebugSampleState"

    static func gameOverViewModel(audioManager: AudioManager) -> GameViewModel {
        let sampleDefaults = UserDefaults(suiteName: sampleDefaultsSuite) ?? .standard
        sampleDefaults.removePersistentDomain(forName: sampleDefaultsSuite)
        let scoreViewModel = ScoreViewModel(
            score: ScoreModel(highScore: 4_100),
            userDefaults: sampleDefaults
        )
        return GameViewModel.makeGameOverSample(scoreViewModel: scoreViewModel, audioManager: audioManager, hits: 6)
    }
}
#endif
