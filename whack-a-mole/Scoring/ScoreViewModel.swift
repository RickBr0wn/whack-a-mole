import Foundation
import Observation

@Observable
final class ScoreViewModel {
    private(set) var score: ScoreModel

    /// Called with the new best whenever the high score rises, so it can be saved.
    @ObservationIgnored
    var onNewHighScore: ((Int) -> Void)?

    var points: Int { score.points }
    var combo: Int { score.combo }
    var multiplier: Int { score.multiplier }
    var highScore: Int { score.highScore }

    init(score: ScoreModel = ScoreModel()) {
        self.score = score
    }

    func apply(_ newScore: ScoreModel) {
        guard newScore != score else { return }
        let previousBest = score.highScore
        let highScore = max(newScore.highScore, previousBest)
        score = ScoreModel(points: newScore.points, combo: newScore.combo, highScore: highScore)
        if highScore > previousBest { onNewHighScore?(highScore) }
    }

    /// Brings in the best score saved from earlier sessions.
    func restoreHighScore(_ saved: Int) {
        guard saved > score.highScore else { return }
        score = ScoreModel(points: score.points, combo: score.combo, highScore: saved)
    }

    /// Switches to another mode's best, which may be lower than the current one.
    func setHighScore(_ best: Int) {
        score = ScoreModel(points: score.points, combo: score.combo, highScore: best)
    }

    func resetHighScore() {
        score = ScoreModel(points: score.points, combo: score.combo, highScore: 0)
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
