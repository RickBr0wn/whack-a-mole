import XCTest
@testable import whack_a_mole

final class HammerStrikeQueueTests: XCTestCase {

    private let position = GridPosition(column: 1, row: 1)

    func test_add_keepsStrikesInOrder() {
        var queue = HammerStrikeQueue()
        let first = HammerStrike(position: position)
        let second = HammerStrike(position: position)

        queue.add(first)
        queue.add(second)

        XCTAssertEqual(queue.strikes, [first, second])
    }

    func test_add_dropsOldestBeyondCapacity() {
        var queue = HammerStrikeQueue()
        let strikes = (0..<(HammerStrikeQueue.capacity + 2)).map { _ in HammerStrike(position: position) }

        strikes.forEach { queue.add($0) }

        XCTAssertEqual(queue.strikes, Array(strikes.suffix(HammerStrikeQueue.capacity)))
    }

    func test_add_ignoresTheSameStrikeTwice() {
        var queue = HammerStrikeQueue()
        let strike = HammerStrike(position: position)

        queue.add(strike)
        queue.add(strike)

        XCTAssertEqual(queue.strikes.count, 1)
    }
}

final class HammerSwingCurveTests: XCTestCase {

    func test_swing_startsRaised_andChopsDownToImpactQuickly() {
        let poses = HammerSwingCurve.poses

        XCTAssertEqual(poses[0].angle, HammerSwingCurve.raisedAngle)
        XCTAssertEqual(poses[1].angle, HammerSwingCurve.impactAngle)
        XCTAssertLessThanOrEqual(HammerSwingCurve.timeToImpact, 0.08)
    }

    func test_swing_squashesOnlyAtImpact() {
        let squashed = HammerSwingCurve.poses.filter { $0.squash < 1 }

        XCTAssertEqual(squashed.count, 1)
        XCTAssertEqual(squashed[0].angle, HammerSwingCurve.impactAngle)
    }

    func test_swing_endsInvisible_withinAThirdOfASecond() {
        XCTAssertEqual(HammerSwingCurve.poses.last?.opacity, 0)
        XCTAssertLessThanOrEqual(HammerSwingCurve.totalDuration, 0.35)
    }
}

final class BoardStrikePointTests: XCTestCase {

    private let layout = BoardLayout(fitting: CGSize(width: 400, height: 300), columns: 3, rows: 3)

    func test_cellOrigin_firstCell_isGridCornerWhenCentred() {
        let container = CGSize(width: 500, height: 300)
        let origin = layout.cellOrigin(column: 0, row: 0, in: container)

        XCTAssertEqual(origin.x, (500 - layout.gridSize.width) / 2, accuracy: 0.001)
        XCTAssertEqual(origin.y, (300 - layout.gridSize.height) / 2, accuracy: 0.001)
    }

    func test_cellOrigin_stepsByCellPlusSpacing() {
        let container = CGSize(width: 500, height: 300)
        let first = layout.cellOrigin(column: 0, row: 0, in: container)
        let next = layout.cellOrigin(column: 1, row: 2, in: container)

        XCTAssertEqual(next.x - first.x, layout.cellWidth + layout.horizontalSpacing, accuracy: 0.001)
        XCTAssertEqual(next.y - first.y, 2 * (layout.cellHeight + layout.verticalSpacing), accuracy: 0.001)
    }

    func test_strikePoint_usesTheTouch_whenThereIsOne() {
        let container = CGSize(width: 500, height: 300)
        let origin = layout.cellOrigin(column: 2, row: 1, in: container)

        let point = layout.strikePoint(column: 2, row: 1, touch: CGPoint(x: 0.25, y: 0.5), in: container)

        XCTAssertEqual(point.x, origin.x + 0.25 * layout.cellWidth, accuracy: 0.001)
        XCTAssertEqual(point.y, origin.y + 0.5 * layout.cellHeight, accuracy: 0.001)
    }

    func test_strikePoint_aimsAtTheHoleCentre_withoutATouch() {
        let container = CGSize(width: 500, height: 300)
        let origin = layout.cellOrigin(column: 0, row: 0, in: container)

        let point = layout.strikePoint(column: 0, row: 0, touch: nil, in: container)

        XCTAssertEqual(point.x, origin.x + layout.cellWidth / 2, accuracy: 0.001)
        XCTAssertEqual(point.y, origin.y + layout.cellWidth / 2, accuracy: 0.001)
    }
}
