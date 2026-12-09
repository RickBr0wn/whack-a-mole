import SwiftUI
import XCTest
@testable import whack_a_mole

final class ChinStrapShapeTests: XCTestCase {

    private let rect = CGRect(x: 0, y: 0, width: 100, height: 100)

    func test_theStrap_isSymmetric_aboutTheFace() {
        let bounds = ChinStrapShape().path(in: rect).boundingRect

        XCTAssertEqual(bounds.midX, rect.midX, accuracy: 0.5)
    }

    func test_theStrap_runsFromTheBrim_toBelowTheMouth() {
        let bounds = ChinStrapShape().path(in: rect).boundingRect

        XCTAssertEqual(bounds.minY, 20, accuracy: 0.5, "starts at the brim")
        XCTAssertGreaterThan(bounds.maxY, 45, "passes below the teeth, which sit around 0.45")
        XCTAssertLessThanOrEqual(bounds.maxY, 60, "stays on the face, ending at the top of the belly")
    }
}
