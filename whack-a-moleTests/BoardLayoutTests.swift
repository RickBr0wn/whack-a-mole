import XCTest
@testable import whack_a_mole

final class BoardLayoutTests: XCTestCase {

    func test_cellHeightRatio_isMolePlusHalfAHole() {
        XCTAssertEqual(BoardLayout.cellHeightRatio, 0.5 + 0.5 * 107 / 261, accuracy: 0.0001)
    }

    func test_heightLimited_gridFillsHeightExactly() {
        let layout = BoardLayout(fitting: CGSize(width: 2_000, height: 300), columns: 3, rows: 3)

        XCTAssertEqual(layout.gridSize.height, 300, accuracy: 0.001)
        XCTAssertLessThan(layout.gridSize.width, 2_000)
    }

    func test_widthLimited_gridFillsWidthExactly() {
        let layout = BoardLayout(fitting: CGSize(width: 300, height: 2_000), columns: 3, rows: 3)

        XCTAssertEqual(layout.gridSize.width, 300, accuracy: 0.001)
        XCTAssertLessThan(layout.gridSize.height, 2_000)
    }

    func test_spacing_scalesWithCellWidth() {
        let small = BoardLayout(fitting: CGSize(width: 300, height: 300), columns: 3, rows: 3)
        let large = BoardLayout(fitting: CGSize(width: 600, height: 600), columns: 3, rows: 3)

        XCTAssertEqual(large.cellWidth, small.cellWidth * 2, accuracy: 0.001)
        XCTAssertEqual(large.horizontalSpacing, small.horizontalSpacing * 2, accuracy: 0.001)
    }

    func test_gridWidthForHeight_matchesAHeightLimitedLayout() {
        let width = BoardLayout.gridWidth(forHeight: 250, columns: 3, rows: 3)
        let layout = BoardLayout(fitting: CGSize(width: width, height: 250), columns: 3, rows: 3)

        XCTAssertEqual(layout.gridSize.height, 250, accuracy: 0.001)
        XCTAssertEqual(layout.gridSize.width, width, accuracy: 0.001)
    }

    func test_degenerateSpace_givesZeroCells() {
        let layout = BoardLayout(fitting: CGSize(width: -10, height: 0), columns: 0, rows: 0)

        XCTAssertEqual(layout.cellWidth, 0)
        XCTAssertEqual(layout.columns, 1)
    }

    func test_marqueeBulbs_spanTheInsetWidthEvenly() {
        let centres = MarqueeLayout.bulbCentres(width: 200, inset: 20, preferredSpacing: 40)

        XCTAssertEqual(centres.first, 20)
        XCTAssertEqual(centres.last!, 180, accuracy: 0.001)
        XCTAssertEqual(centres.count, 5)
    }

    func test_marqueeBulbs_noneWhenTooNarrow() {
        XCTAssertTrue(MarqueeLayout.bulbCentres(width: 30, inset: 20, preferredSpacing: 40).isEmpty)
    }
}
