import XCTest
@testable import whack_a_mole

final class SeededGeneratorTests: XCTestCase {

    private func values(seed: UInt64, count: Int) -> [UInt64] {
        var generator = SeededGenerator(seed: seed)
        return (0..<count).map { _ in generator.next() }
    }

    func test_next_producesSameSequence_forSameSeed() {
        XCTAssertEqual(values(seed: 42, count: 100), values(seed: 42, count: 100))
    }

    func test_next_producesDifferentSequences_forDifferentSeeds() {
        XCTAssertNotEqual(values(seed: 1, count: 10), values(seed: 2, count: 10))
    }

    func test_next_matchesSplitMix64ReferenceValues_forSeedZero() {
        XCTAssertEqual(
            values(seed: 0, count: 3),
            [0xE220_A839_7B1D_CDAF, 0x6E78_9E6A_A1B9_65F4, 0x06C4_5D18_8009_454F]
        )
    }

    func test_next_doesNotRepeatWithinShortSequence() {
        let sequence = values(seed: 7, count: 1_000)

        XCTAssertEqual(Set(sequence).count, sequence.count)
    }

    func test_randomElement_isReproducible_whenPassedAsGenerator() {
        let holes = Array(0..<9)
        var first = SeededGenerator(seed: 99)
        var second = SeededGenerator(seed: 99)

        let firstPicks = (0..<20).compactMap { _ in holes.randomElement(using: &first) }
        let secondPicks = (0..<20).compactMap { _ in holes.randomElement(using: &second) }

        XCTAssertEqual(firstPicks, secondPicks)
    }

    func test_randomDouble_staysInUnitRange() {
        var generator = SeededGenerator(seed: 2026)

        for _ in 0..<1_000 {
            let value = Double.random(in: 0..<1, using: &generator)
            XCTAssertTrue((0..<1).contains(value))
        }
    }
}
