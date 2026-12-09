import Foundation

final class AudioDirector: GameEventListener {
    private let player: SoundPlaying

    init(player: SoundPlaying) {
        self.player = player
    }

    nonisolated static func cues(for event: GameEvent) -> [SoundCue] {
        switch event {
        case .cracked, .hit:
            [.whack]
        case .bombHit:
            [.bombExplosion]
        case .roundEnded:
            [.gameOver]
        case .spawned, .escaped, .emptyTap, .comboChanged, .levelUp, .heartLost, .feverStarted, .feverEnded, .perfect:
            []
        }
    }

    func handle(_ events: [GameEvent]) {
        let cues = events.flatMap(Self.cues(for:))
        guard !cues.isEmpty else { return }
        let player = player
        Task {
            for cue in cues {
                await player.play(cue)
            }
        }
    }
}
