import Foundation

/// A haptic the game can play, independent of how the device produces it.
nonisolated enum HapticFeedback: Equatable, Sendable {
    case lightImpact
    case mediumImpact
    case rigidImpact
    case heavyImpact
    case error
    case success
}

@MainActor
protocol HapticPlaying: AnyObject {
    func play(_ feedback: HapticFeedback)
}
