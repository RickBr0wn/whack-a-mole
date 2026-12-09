import Foundation

nonisolated enum GameState: Sendable, Equatable {
    case idle
    case playing
    case gameOver
}
