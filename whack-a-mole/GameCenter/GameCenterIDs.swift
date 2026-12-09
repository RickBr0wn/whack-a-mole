import Foundation

/// The ids registered in App Store Connect. They must match exactly, and
/// can never be changed once a build using them is live.
nonisolated enum GameCenterIDs {
    static let prefix = "co.uk.rickbrown.whackamole"

    /// Only the modes with one shared round to compare on: Endless (pure
    /// skill, no clock) and the Daily (everyone plays the same seed).
    static func leaderboard(for mode: GameMode) -> String? {
        switch mode {
        case .endless: "\(prefix).leaderboard.endless"
        case .daily: "\(prefix).leaderboard.daily"
        case .classic: nil
        }
    }

    static func achievement(_ achievement: Achievement) -> String {
        "\(prefix).achievement.\(achievement.id)"
    }
}
