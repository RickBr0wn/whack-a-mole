import XCTest
@testable import whack_a_mole

final class MoleVariantTests: XCTestCase {

    func test_kinds() {
        XCTAssertEqual(MoleVariant.plain.kind, .mole)
        XCTAssertEqual(MoleVariant.helmet.kind, .hatMole)
        XCTAssertEqual(MoleVariant.golden.kind, .goldenMole)
    }

    func test_basePoints_followTheDesignBible() {
        XCTAssertEqual(MoleVariant.plain.basePoints, 100)
        XCTAssertEqual(MoleVariant.helmet.basePoints, 250)
        XCTAssertEqual(MoleVariant.golden.basePoints, 500)
    }

    func test_onlyTheHelmetMole_needsTwoHits() {
        XCTAssertEqual(MoleVariant.allCases.filter { $0.hitsToDefeat == 2 }, [.helmet])
    }

    func test_goldenMole_isUpBriefly_othersUseTheStandardTime() {
        XCTAssertEqual(MoleVariant.golden.visibleDuration(standard: 1.4), 0.6)
        XCTAssertEqual(MoleVariant.plain.visibleDuration(standard: 1.4), 1.4)
        XCTAssertEqual(MoleVariant.helmet.visibleDuration(standard: 1.4), 1.4)
    }

    func test_onlyBonusMoles_escapeWithoutBreakingTheCombo() {
        XCTAssertEqual(MoleVariant.allCases.filter { !$0.breaksComboOnEscape }, [.golden, .ice])
    }

    func test_moleModel_wearsHat_onlyForHelmetVariant() {
        let position = GridPosition(column: 0, row: 0)

        XCTAssertTrue(MoleModel(position: position, wearsHat: true).wearsHat)
        XCTAssertEqual(MoleModel(position: position, wearsHat: true).variant, .helmet)
        XCTAssertFalse(MoleModel(position: position, variant: .golden).wearsHat)
    }
}

final class GoldenMoleEngineTests: XCTestCase {

    private let spot = GridPosition(column: 1, row: 1)

    private func makeEngine(goldenMoleProbability: Double = 0) -> GameEngine {
        var configuration = GameEngine.Configuration()
        configuration.perfectWindow = 0
        configuration.roundDuration = nil
        configuration.bombProbability = 0
        configuration.goldenMoleProbability = goldenMoleProbability
        var engine = GameEngine(configuration: configuration, generator: SeededGenerator(seed: 4))
        engine.start()
        return engine
    }

    func test_goldenMole_spawnsWithItsShortWindow() {
        var engine = makeEngine()

        let events = engine.spawnMole(at: spot, variant: .golden)

        XCTAssertEqual(engine.moles[0].visibleDuration, GameConstants.goldenMoleVisibleDuration)
        XCTAssertEqual(events, [.spawned(id: engine.moles[0].id, kind: .goldenMole, position: spot)])
    }

    func test_hittingAGoldenMole_scoresFiveHundred_andGrowsTheCombo() {
        var engine = makeEngine()
        engine.spawnMole(at: spot, variant: .golden)

        let events = engine.tap(at: spot)

        XCTAssertEqual(engine.score.points, GameConstants.goldenMolePoints)
        XCTAssertEqual(engine.score.combo, 1)
        XCTAssertTrue(events.contains { if case .hit(_, .goldenMole, _, 500) = $0 { true } else { false } })
    }

    func test_goldenMoleEscaping_keepsTheCombo() {
        var engine = makeEngine()
        engine.spawnMole(at: GridPosition(column: 0, row: 0))
        _ = engine.tap(at: GridPosition(column: 0, row: 0))
        engine.spawnMole(at: spot, variant: .golden)

        let events = engine.advance(by: GameConstants.goldenMoleVisibleDuration + GameConstants.hitStopOnHit + 0.01)

        XCTAssertTrue(engine.moles.allSatisfy { $0.position != spot })
        XCTAssertEqual(engine.score.combo, 1)
        XCTAssertTrue(events.contains { if case .escaped(_, .goldenMole, _) = $0 { true } else { false } })
        XCTAssertFalse(events.contains { $0.isComboBreak })
    }

    func test_goldenMoles_spawnAtRoughlyTheirConfiguredRate() {
        var engine = makeEngine(goldenMoleProbability: 0.25)
        var golden = 0
        var total = 0

        for _ in 0..<400 {
            for event in engine.advance(by: GameConstants.defaultSpawnInterval) {
                guard case .spawned(_, let kind, _) = event else { continue }
                total += 1
                if kind == .goldenMole { golden += 1 }
            }
        }

        let rate = Double(golden) / Double(max(total, 1))
        XCTAssertGreaterThan(total, 100)
        XCTAssertEqual(rate, 0.25, accuracy: 0.08)
    }

    func test_noGoldenMoles_whenTheirProbabilityIsZero() {
        var engine = makeEngine(goldenMoleProbability: 0)

        let events = engine.advance(by: 120)

        XCTAssertFalse(events.contains { if case .spawned(_, .goldenMole, _) = $0 { true } else { false } })
    }
}

@MainActor
final class GoldenMoleViewModelTests: XCTestCase {

    func test_goldenMole_hasGoldCoat_noHat_andSparklesUntilHit() {
        var mole = MoleModel(position: GridPosition(column: 0, row: 0), variant: .golden)
        let viewModel = MoleViewModel(mole: mole)

        XCTAssertEqual(viewModel.coat, .gold)
        XCTAssertEqual(viewModel.headgear, MoleHeadgear.none)
        XCTAssertTrue(viewModel.hasSparkles)

        mole.isHit = true
        XCTAssertFalse(MoleViewModel(mole: mole).hasSparkles)
    }

    func test_ordinaryMoles_areBrown_withoutSparkles() {
        let viewModel = MoleViewModel(mole: MoleModel(position: GridPosition(column: 0, row: 0)))

        XCTAssertEqual(viewModel.coat, .brown)
        XCTAssertFalse(viewModel.hasSparkles)
    }
}

final class SparkleFieldTests: XCTestCase {

    func test_sparkles_stayInsideTheMolesFrame() {
        for sparkle in SparkleField.sparkles(at: 3.21) {
            XCTAssertTrue((0...1).contains(sparkle.x))
            XCTAssertTrue((0...1).contains(sparkle.y))
            XCTAssertTrue((0...1).contains(sparkle.scale))
        }
    }

    func test_sparkles_twinkle_outOfStep() {
        let scales = SparkleField.sparkles(at: 1.0).map(\.scale)

        XCTAssertGreaterThan(Set(scales.map { ($0 * 100).rounded() }).count, 2)
    }

    func test_eachSparkle_repeatsEveryPeriod() {
        let now = SparkleField.sparkles(at: 2)
        let later = SparkleField.sparkles(at: 2 + SparkleField.period)

        for (a, b) in zip(now, later) {
            XCTAssertEqual(a.scale, b.scale, accuracy: 1e-6)
        }
    }
}

final class CoinBurstTests: XCTestCase {

    func test_goldenHit_throwsCoins_ordinaryHitDoesNot() {
        let spot = GridPosition(column: 0, row: 1)

        XCTAssertEqual(BoardEffect.burst(for: .hit(id: UUID(), kind: .goldenMole, position: spot, points: 500))?.0, .coins)
        XCTAssertEqual(BoardEffect.burst(for: .hit(id: UUID(), kind: .mole, position: spot, points: 100))?.0, .hit)
    }

    func test_coinBurst_containsCoinsAndStars_launchingUpward() {
        var system = ParticleSystem(seed: 2)

        system.emit(.coins, at: .zero, time: 0)

        XCTAssertEqual(Set(system.particles.map(\.kind)), [.coin, .star])
        XCTAssertTrue(system.particles.allSatisfy { $0.velocity.dy < 0 })
    }
}
