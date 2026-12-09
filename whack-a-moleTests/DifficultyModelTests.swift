import XCTest
@testable import whack_a_mole

extension SpawnTable {
    /// The same difficulty curve with fixed odds at every level, so tests can
    /// control what spawns while still levelling up.
    func withWeights(_ weights: SpawnWeights) -> SpawnTable {
        SpawnTable(stages: stages.map {
            SpawnStage(fromLevel: $0.fromLevel, weights: weights, intervalScale: $0.intervalScale, visibleScale: $0.visibleScale)
        })
    }
}

final class SpawnWeightsTests: XCTestCase {

    private let weights = SpawnWeights(plain: 50, helmet: 20, golden: 5, ice: 5, bomb: 20)

    func test_probabilities_areWeightsOverTheTotal_andSumToOne() {
        XCTAssertEqual(weights.probability(of: .bomb), 0.2, accuracy: 1e-9)
        XCTAssertEqual(weights.probability(of: .mole(.plain)), 0.5, accuracy: 1e-9)
        XCTAssertEqual(SpawnChoice.all.map(weights.probability(of:)).reduce(0, +), 1, accuracy: 1e-9)
    }

    func test_choose_walksTheCumulativeOdds() {
        XCTAssertEqual(weights.choose(roll: 0), .bomb)
        XCTAssertEqual(weights.choose(roll: 0.199), .bomb)
        XCTAssertEqual(weights.choose(roll: 0.2), .mole(.golden))
        XCTAssertEqual(weights.choose(roll: 0.26), .mole(.ice))
        XCTAssertEqual(weights.choose(roll: 0.31), .mole(.helmet))
        XCTAssertEqual(weights.choose(roll: 0.999), .mole(.plain))
    }

    func test_zeroWeight_isNeverChosen() {
        let noBombs = SpawnWeights(plain: 1, helmet: 0, golden: 0, ice: 0, bomb: 0)

        for roll in stride(from: 0.0, to: 1.0, by: 0.01) {
            XCTAssertEqual(noBombs.choose(roll: roll), .mole(.plain))
        }
    }

    func test_withoutIce_removesOnlyIce() {
        let result = weights.withoutIce

        XCTAssertEqual(result.ice, 0)
        XCTAssertEqual(result.bomb, weights.bomb)
        XCTAssertEqual(result.plain, weights.plain)
    }

    func test_shares_fillTheRestWithPlainMoles() {
        let result = SpawnWeights.shares(bomb: 0.1, helmet: 0.3)

        XCTAssertEqual(result.probability(of: .mole(.plain)), 0.6, accuracy: 1e-9)
        XCTAssertEqual(result.probability(of: .bomb), 0.1, accuracy: 1e-9)
    }

    func test_seededDraws_matchTheConfiguredOdds() {
        let director = SpawnDirector(table: .uniform(weights), baseSpawnInterval: 1, baseVisibleDuration: 1.5)
        var generator = SeededGenerator(seed: 42)
        var counts: [SpawnChoice: Int] = [:]
        let draws = 20_000

        for _ in 0..<draws {
            counts[director.choose(atLevel: 1, isTimed: true, using: &generator), default: 0] += 1
        }

        for choice in SpawnChoice.all {
            XCTAssertEqual(Double(counts[choice, default: 0]) / Double(draws), weights.probability(of: choice), accuracy: 0.015, "\(choice)")
        }
    }
}

final class SpawnTableTests: XCTestCase {

    func test_stage_isTheLastOneReached() {
        let table = SpawnTable.classic

        XCTAssertEqual(table.stage(forLevel: 1).fromLevel, 1)
        XCTAssertEqual(table.stage(forLevel: 3).fromLevel, 3)
        XCTAssertEqual(table.stage(forLevel: 99).fromLevel, table.stages.last?.fromLevel)
    }

    func test_classic_getsHarderEveryStage() {
        let stages = SpawnTable.classic.stages

        for (easier, harder) in zip(stages, stages.dropFirst()) {
            XCTAssertGreaterThan(harder.weights.probability(of: .bomb), easier.weights.probability(of: .bomb))
            XCTAssertLessThan(harder.intervalScale, easier.intervalScale)
            XCTAssertLessThan(harder.visibleScale, easier.visibleScale)
        }
    }

    func test_classic_warmUp_isMostlyPlainMoles_withFewBombs() {
        let warmUp = SpawnTable.classic.stage(forLevel: 1).weights

        XCTAssertGreaterThan(warmUp.probability(of: .mole(.plain)), 0.7)
        XCTAssertLessThanOrEqual(warmUp.probability(of: .bomb), 0.1)
    }

    func test_bonusMoles_stayRare_atEveryLevel() {
        for stage in SpawnTable.endless.stages {
            let bonus = stage.weights.probability(of: .mole(.golden)) + stage.weights.probability(of: .mole(.ice))
            XCTAssertLessThanOrEqual(bonus, 0.11)
            XCTAssertGreaterThan(stage.weights.probability(of: .mole(.golden)), 0)
        }
    }

    func test_bombs_neverOutnumberMoles() {
        for stage in SpawnTable.endless.stages {
            XCTAssertLessThan(stage.weights.probability(of: .bomb), 0.5)
        }
    }

    func test_endless_continuesPastClassic() {
        XCTAssertGreaterThan(SpawnTable.endless.stages.count, SpawnTable.classic.stages.count)
        XCTAssertEqual(Array(SpawnTable.endless.stages.prefix(SpawnTable.classic.stages.count)), SpawnTable.classic.stages)
    }

    func test_aSixtySecondRound_playsThroughFourLevels() {
        XCTAssertEqual(Int(GameConstants.roundDuration / GameConstants.levelUpInterval), 4)
    }
}

final class SpawnDirectorTests: XCTestCase {

    private let director = SpawnDirector(table: .classic, baseSpawnInterval: 1, baseVisibleDuration: 1.5)

    func test_difficulty_scalesTheBaseTimings() {
        let level2 = director.difficulty(atLevel: 2)

        XCTAssertEqual(level2.level, 2)
        XCTAssertEqual(level2.spawnInterval, 0.85, accuracy: 1e-9)
        XCTAssertEqual(level2.visibleDuration, 1.5 * 0.87, accuracy: 1e-9)
    }

    func test_difficulty_neverDropsBelowTheMinimums() {
        let fast = SpawnDirector(table: .endless, baseSpawnInterval: 0.2, baseVisibleDuration: 0.3)

        let result = fast.difficulty(atLevel: 50)

        XCTAssertEqual(result.spawnInterval, GameConstants.minimumSpawnInterval)
        XCTAssertEqual(result.visibleDuration, GameConstants.minimumMoleVisibleDuration)
    }

    func test_untimedRounds_neverGetIceMoles() {
        XCTAssertEqual(director.weights(atLevel: 1, isTimed: false).ice, 0)
        XCTAssertGreaterThan(director.weights(atLevel: 1, isTimed: true).ice, 0)
    }

    func test_choose_isDeterministic_forASeed() {
        var first = SeededGenerator(seed: 8)
        var second = SeededGenerator(seed: 8)

        let a = (0..<50).map { _ in director.choose(atLevel: 3, isTimed: true, using: &first) }
        let b = (0..<50).map { _ in director.choose(atLevel: 3, isTimed: true, using: &second) }

        XCTAssertEqual(a, b)
    }
}
