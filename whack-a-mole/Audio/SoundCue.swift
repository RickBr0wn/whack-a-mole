import Foundation

nonisolated enum SoundCue: String, CaseIterable, Sendable {
    case whack
    case bombExplosion = "bomb_explosion"
    case gameOver = "game_over"

    var resourceName: String { rawValue }
}

nonisolated protocol SoundPlaying: Sendable {
    func play(_ cue: SoundCue) async
}
