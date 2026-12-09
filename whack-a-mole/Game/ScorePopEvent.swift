import Foundation

struct ScorePopEvent: Identifiable, Equatable, Sendable {
    let id = UUID()
    let position: GridPosition
    let points: Int
}
