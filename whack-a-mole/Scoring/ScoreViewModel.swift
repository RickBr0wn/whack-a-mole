import Foundation
import Observation

@Observable
final class ScoreViewModel {
    private static let highScoreKey = "highScore"

    private(set) var score: ScoreModel

    private let userDefaults: UserDefaults

    var points: Int { score.points }
    var combo: Int { score.combo }
    var multiplier: Int { score.multiplier }
    var highScore: Int { score.highScore }

    init(score: ScoreModel = ScoreModel(), userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        let persistedHighScore = userDefaults.integer(forKey: Self.highScoreKey)
        self.score = ScoreModel(
            points: score.points,
            combo: score.combo,
            highScore: max(score.highScore, persistedHighScore)
        )
    }

    func apply(_ newScore: ScoreModel) {
        guard newScore != score else { return }
        let highScore = max(newScore.highScore, score.highScore)
        score = ScoreModel(points: newScore.points, combo: newScore.combo, highScore: highScore)
        userDefaults.set(highScore, forKey: Self.highScoreKey)
    }

    func reset() {
        score = ScoreModel(points: 0, combo: 0, highScore: score.highScore)
    }
}

extension ScoreViewModel {
    static var preview: ScoreViewModel {
        ScoreViewModel(score: ScoreModel(points: 1_450, combo: 7, highScore: 2_800))
    }
}
