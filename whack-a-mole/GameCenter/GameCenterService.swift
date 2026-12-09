import Foundation
import GameKit

/// What the game asks of Game Center. Everything is fire-and-forget: if the
/// player isn't signed in, or the network is down, the game carries on.
protocol GameCenterReporting: AnyObject {
    /// `onSignedIn` runs once sign-in succeeds, to catch up on anything
    /// earned while signed out.
    func authenticate(onSignedIn: @escaping () -> Void)
    func submit(score: Int, mode: GameMode) async
    func report(_ achievements: [Achievement]) async
}

/// Stands in when Game Center isn't wanted: tests, previews, screenshots.
final class NoGameCenter: GameCenterReporting {
    func authenticate(onSignedIn: @escaping () -> Void) {}
    func submit(score: Int, mode: GameMode) async {}
    func report(_ achievements: [Achievement]) async {}
}

/// The real thing, built on `GKLocalPlayer`.
final class GameCenterService: GameCenterReporting {
    private(set) var isAuthenticated = false

    /// Signs in quietly. If Game Center wants to show its sign-in sheet we
    /// don't: interrupting the menu to ask isn't worth it, and players who
    /// want it can sign in from Settings. The handler is GameKit's own
    /// callback API, so it's bridged here rather than wrapped in async.
    func authenticate(onSignedIn: @escaping () -> Void) {
        GKLocalPlayer.local.authenticateHandler = { [weak self] _, _ in
            Task { @MainActor in
                guard let self else { return }
                let wasAuthenticated = self.isAuthenticated
                self.isAuthenticated = GKLocalPlayer.local.isAuthenticated
                if self.isAuthenticated, !wasAuthenticated { onSignedIn() }
            }
        }
    }

    func submit(score: Int, mode: GameMode) async {
        guard isAuthenticated, score > 0, let id = GameCenterIDs.leaderboard(for: mode) else { return }
        try? await GKLeaderboard.submitScore(score, context: 0, player: GKLocalPlayer.local, leaderboardIDs: [id])
    }

    func report(_ achievements: [Achievement]) async {
        guard isAuthenticated, !achievements.isEmpty else { return }
        let reports = achievements.map { achievement in
            let report = GKAchievement(identifier: GameCenterIDs.achievement(achievement))
            report.percentComplete = 100
            report.showsCompletionBanner = false
            return report
        }
        try? await GKAchievement.report(reports)
    }
}
