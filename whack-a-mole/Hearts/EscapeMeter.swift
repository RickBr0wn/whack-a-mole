import Foundation

/// In Endless, every few moles that get away cost a heart. This counts the
/// escapes toward the next lost heart.
nonisolated struct EscapeMeter: Equatable, Sendable {
    let escapes: Int
    let perHeart: Int

    init(penalisedEscapes: Int, perHeart: Int) {
        self.perHeart = max(1, perHeart)
        self.escapes = penalisedEscapes % self.perHeart
    }

    var isOneAway: Bool { escapes == perHeart - 1 }
}
