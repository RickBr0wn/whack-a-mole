import Foundation

struct ScoreModel: Equatable, Sendable {
    var points: Int
    var combo: Int
    var highScore: Int

    init(points: Int = 0, combo: Int = 0, highScore: Int = 0) {
        self.points = points
        self.combo = combo
        self.highScore = highScore
    }

    /// A flat bonus on top of a hit: no combo change, no multiplier.
    func adding(bonus: Int) -> ScoreModel {
        let newPoints = points + max(0, bonus)
        return ScoreModel(points: newPoints, combo: combo, highScore: max(highScore, newPoints))
    }

    /// The multiplier the current combo has reached.
    var multiplier: Int { ScoreMultiplier.tier(forCombo: combo) }

    /// A hit grows the combo, then scores `basePoints` times the tier that
    /// combo reaches; a miss resets the combo and scores nothing.
    func adding(hit: Bool, basePoints: Int = GameConstants.basePointsPerHit) -> ScoreModel {
        guard hit else {
            return ScoreModel(points: points, combo: 0, highScore: highScore)
        }

        let newCombo = combo + 1
        let newPoints = points + basePoints * ScoreMultiplier.tier(forCombo: newCombo)
        return ScoreModel(points: newPoints, combo: newCombo, highScore: max(highScore, newPoints))
    }
}

/// Combo streaks raise the multiplier in steps, capped at ×4, so a long streak
/// is rewarded without scores running away.
nonisolated enum ScoreMultiplier {
    /// The combo at which each tier starts, from ×1 upward.
    static let thresholds = [0, 5, 10, 20]

    static var maximum: Int { thresholds.count }

    static func tier(forCombo combo: Int) -> Int {
        thresholds.lastIndex(where: { combo >= $0 }).map { $0 + 1 } ?? 1
    }
}
