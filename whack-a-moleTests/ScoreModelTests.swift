import XCTest
@testable import whack_a_mole

final class ScoreModelTests: XCTestCase {

    func test_adding_hit_incrementsComboAndAddsPoints() {
        let score = ScoreModel()

        let result = score.adding(hit: true)

        XCTAssertEqual(result.combo, 1)
        XCTAssertEqual(result.points, GameConstants.basePointsPerHit)
    }

    func test_adding_hitsBelowTheFirstTier_scoreBasePointsEach() {
        let score = ScoreModel()

        let afterFourHits = (0..<4).reduce(score) { result, _ in result.adding(hit: true) }

        XCTAssertEqual(afterFourHits.combo, 4)
        XCTAssertEqual(afterFourHits.points, GameConstants.basePointsPerHit * 4)
    }

    func test_adding_fifthHitInARow_isTheFirstDoubled() {
        let score = ScoreModel(points: 400, combo: 4)

        let result = score.adding(hit: true)

        XCTAssertEqual(result.points, 400 + GameConstants.basePointsPerHit * 2)
    }

    func test_adding_streakScore_followsTheTiers() {
        let afterTwentyHits = (0..<20).reduce(ScoreModel()) { result, _ in result.adding(hit: true) }

        let expected = GameConstants.basePointsPerHit * (4 * 1 + 5 * 2 + 10 * 3 + 1 * 4)
        XCTAssertEqual(afterTwentyHits.points, expected)
    }

    func test_adding_miss_resetsComboToZero_keepsPoints() {
        let score = ScoreModel(points: 300, combo: 3, highScore: 300)

        let result = score.adding(hit: false)

        XCTAssertEqual(result.combo, 0)
        XCTAssertEqual(result.points, 300)
    }

    func test_adding_hit_updatesHighScore_whenPointsExceedPrevious() {
        let score = ScoreModel(points: 0, combo: 0, highScore: 50)

        let result = score.adding(hit: true)

        XCTAssertEqual(result.highScore, GameConstants.basePointsPerHit)
    }

    func test_adding_hit_keepsHighScore_whenPointsDoNotExceedPrevious() {
        let score = ScoreModel(points: 0, combo: 0, highScore: 1000)

        let result = score.adding(hit: true)

        XCTAssertEqual(result.highScore, 1000)
    }

    func test_adding_miss_keepsHighScore() {
        let score = ScoreModel(points: 300, combo: 3, highScore: 500)

        let result = score.adding(hit: false)

        XCTAssertEqual(result.highScore, 500)
    }

    func test_adding_hit_withBasePoints_scoresThoseTimesTheTier() {
        let score = ScoreModel(combo: 9)

        let result = score.adding(hit: true, basePoints: GameConstants.helmetMolePoints)

        XCTAssertEqual(result.points, GameConstants.helmetMolePoints * 3)
    }

    func test_addingBonus_addsFlatPoints_keepsCombo_andRaisesHighScore() {
        let score = ScoreModel(points: 100, combo: 3, highScore: 120)

        let result = score.adding(bonus: 50)

        XCTAssertEqual(result.points, 150)
        XCTAssertEqual(result.combo, 3)
        XCTAssertEqual(result.highScore, 150)
    }

    func test_addingBonus_ignoresNegativeAmounts() {
        XCTAssertEqual(ScoreModel(points: 100).adding(bonus: -40).points, 100)
    }

    func test_multiplier_reflectsTheCurrentCombo() {
        XCTAssertEqual(ScoreModel(combo: 0).multiplier, 1)
        XCTAssertEqual(ScoreModel(combo: 7).multiplier, 2)
        XCTAssertEqual(ScoreModel(combo: 25).multiplier, 4)
    }

    func test_miss_dropsTheMultiplierBackToOne() {
        let result = ScoreModel(points: 5_000, combo: 15).adding(hit: false)

        XCTAssertEqual(result.multiplier, 1)
    }
}

final class ScoreMultiplierTests: XCTestCase {

    func test_tiers_matchTheDesignBible() {
        let expected: [(combo: Int, tier: Int)] = [
            (0, 1), (4, 1), (5, 2), (9, 2), (10, 3), (19, 3), (20, 4), (500, 4),
        ]
        for (combo, tier) in expected {
            XCTAssertEqual(ScoreMultiplier.tier(forCombo: combo), tier, "combo \(combo)")
        }
    }

    func test_maximum_isFour() {
        XCTAssertEqual(ScoreMultiplier.maximum, 4)
    }

    func test_tier_neverDecreases_asTheComboGrows() {
        let tiers = (0...40).map(ScoreMultiplier.tier(forCombo:))

        XCTAssertEqual(tiers, tiers.sorted())
    }
}
