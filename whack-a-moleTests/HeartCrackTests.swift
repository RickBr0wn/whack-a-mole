import XCTest
@testable import whack_a_mole

final class HeartCrackTests: XCTestCase {

    private let rect = CGRect(x: 10, y: 20, width: 40, height: 40)

    func test_crack_runsFromAboveTheHeart_toBelowIt() {
        let points = HeartCrack.points(in: rect)

        XCTAssertLessThan(points.first!.y, rect.minY)
        XCTAssertGreaterThan(points.last!.y, rect.maxY)
    }

    func test_crack_runsDownwardOnly() {
        let points = HeartCrack.points(in: rect)

        for (upper, lower) in zip(points, points.dropFirst()) {
            XCTAssertLessThan(upper.y, lower.y)
        }
    }

    func test_crack_staysNearTheMiddle_soEachHalfIsAboutHalf() {
        for point in HeartCrack.points(in: rect) {
            XCTAssertEqual(point.x, rect.midX, accuracy: rect.width * 0.1)
        }
    }
}
