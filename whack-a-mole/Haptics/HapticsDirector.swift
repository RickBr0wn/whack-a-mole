import Foundation

/// Plays a haptic for each game event, per the Design Bible: hits feel heavy,
/// misses light, helmets rigid, and bombs like something went wrong.
final class HapticsDirector: GameEventListener {
    private let player: HapticPlaying
    private let settings: HapticsSettings

    init(player: HapticPlaying, settings: HapticsSettings = HapticsSettings()) {
        self.player = player
        self.settings = settings
    }

    nonisolated static func feedback(for event: GameEvent) -> [HapticFeedback] {
        switch event {
        case .hit:
            [.mediumImpact]
        case .cracked:
            [.rigidImpact]
        case .emptyTap:
            [.lightImpact]
        case .bombHit:
            [.error, .heavyImpact]
        case .feverStarted:
            [.success]
        case .spawned, .escaped, .comboChanged, .levelUp, .roundEnded, .heartLost, .perfect, .feverEnded:
            []
        }
    }

    func handle(_ events: [GameEvent]) {
        guard settings.isEnabled else { return }
        for feedback in events.flatMap(Self.feedback(for:)) {
            player.play(feedback)
        }
    }
}
