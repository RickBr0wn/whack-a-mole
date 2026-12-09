import XCTest
@testable import whack_a_mole

final class HoleAccessibilityTests: XCTestCase {

    func test_places_onAThreeByThreeGrid() {
        func place(_ column: Int, _ row: Int) -> String {
            HoleAccessibility.place(of: GridPosition(column: column, row: row), columns: 3, rows: 3)
        }

        XCTAssertEqual(place(0, 0), "top left")
        XCTAssertEqual(place(1, 0), "top centre")
        XCTAssertEqual(place(2, 0), "top right")
        XCTAssertEqual(place(0, 1), "middle left")
        XCTAssertEqual(place(1, 1), "centre")
        XCTAssertEqual(place(2, 2), "bottom right")
    }

    func test_places_onAFourWideGrid_useFarLeftAndFarRight() {
        let names = (0..<4).map { HoleAccessibility.place(of: GridPosition(column: $0, row: 2), columns: 4, rows: 3) }

        XCTAssertEqual(names, ["bottom far left", "bottom left", "bottom right", "bottom far right"])
    }

    func test_everyHoleOnEveryBoard_hasAUniqueName() {
        for (columns, rows) in [(3, 3), (4, 3), (3, 2)] {
            let names = (0..<rows).flatMap { row in
                (0..<columns).map { HoleAccessibility.place(of: GridPosition(column: $0, row: row), columns: columns, rows: rows) }
            }
            XCTAssertEqual(Set(names).count, columns * rows, "\(columns)x\(rows)")
        }
    }

    func test_occupants_sayWhatMatters() {
        XCTAssertEqual(HoleAccessibility.describe(.empty), "Empty hole")
        XCTAssertEqual(HoleAccessibility.describe(.mole(.golden, isCracked: false, isHit: false)), "Golden mole")
        XCTAssertEqual(HoleAccessibility.describe(.mole(.helmet, isCracked: false, isHit: false)), "Helmet mole, needs two hits")
        XCTAssertEqual(HoleAccessibility.describe(.mole(.helmet, isCracked: true, isHit: false)), "Helmet mole, helmet cracked")
        XCTAssertEqual(HoleAccessibility.describe(.mole(.plain, isCracked: false, isHit: true)), "Whacked mole")
        XCTAssertEqual(HoleAccessibility.describe(.bomb), "Bomb, don't tap")
        XCTAssertEqual(HoleAccessibility.describe(.king(hitsRemaining: 1)), "King Mole, 1 hit left")
        XCTAssertEqual(HoleAccessibility.describe(.king(hitsRemaining: 4)), "King Mole, 4 hits left")
    }

    func test_label_putsTheOccupantFirst() {
        let label = HoleAccessibility.label(for: .mole(.golden, isCracked: false, isHit: false), at: GridPosition(column: 0, row: 0), columns: 3, rows: 3)

        XCTAssertEqual(label, "Golden mole, top left")
    }

    func test_hints_onlyForThingsAppearing() {
        let spawn = GameEvent.spawned(id: UUID(), kind: .goldenMole, position: GridPosition(column: 0, row: 0))
        let king = GameEvent.bossHopped(from: GridPosition(column: 0, row: 0), to: GridPosition(column: 1, row: 1))

        XCTAssertEqual(HoleAccessibility.hint(for: spawn, columns: 3, rows: 3), "Golden mole, top left")
        XCTAssertEqual(HoleAccessibility.hint(for: king, columns: 3, rows: 3), "King Mole, centre")
        XCTAssertNil(HoleAccessibility.hint(for: .comboChanged(from: 1, to: 2), columns: 3, rows: 3))
        XCTAssertNil(HoleAccessibility.hint(for: .emptyTap(position: GridPosition(column: 0, row: 0)), columns: 3, rows: 3))
    }
}

@MainActor
final class GameAccessibilityTests: XCTestCase {

    private func makeViewModel() -> GameViewModel {
        GameViewModel(rules: .classic, scoreViewModel: ScoreViewModel(), audioManager: makeSilentAudioManager(), countdown: .none)
    }

    func test_holes_describeTheirOccupant_andAnnounceArrivals() {
        let viewModel = makeViewModel()
        viewModel.start()
        let topLeft = GridPosition(column: 0, row: 0)
        let bottomRight = GridPosition(column: 2, row: 2)

        XCTAssertEqual(viewModel.accessibilityLabel(at: topLeft), "Empty hole, top left")

        viewModel.spawnMole(at: topLeft, variant: .golden)
        XCTAssertEqual(viewModel.accessibilityLabel(at: topLeft), "Golden mole, top left")
        XCTAssertEqual(viewModel.spokenHint?.text, "Golden mole, top left")

        viewModel.spawnBomb(at: bottomRight)
        XCTAssertEqual(viewModel.accessibilityLabel(at: bottomRight), "Bomb, don't tap, bottom right")
        XCTAssertEqual(viewModel.spokenHint?.text, "Bomb, bottom right")
        viewModel.stop()
    }

    func test_theSameHintTwice_stillCountsAsNew() {
        XCTAssertNotEqual(SpokenHint(text: "Mole, centre"), SpokenHint(text: "Mole, centre"))
    }

    func test_results_areReadAsOneSentence() {
        let results = ResultsViewModel.preview

        XCTAssertEqual(results.spokenSummary, "Time's Up! Score 24,650. New best! \(results.stars) stars. Accuracy 92%, best combo 34, \(results.summary.coinsEarned) coins earned.")
    }

    func test_results_withoutANewBest_dontClaimOne() {
        let summary = RoundSummary(finalScore: 900, previousBest: 5_000, stats: RoundStats(), endReason: .outOfHearts)
        let results = ResultsViewModel(summary: summary, walletBefore: 0)

        XCTAssertFalse(results.spokenSummary.contains("New best"))
        XCTAssertTrue(results.spokenSummary.hasPrefix("Out Of Hearts! Score 900."))
    }
}
