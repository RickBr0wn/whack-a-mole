import XCTest
@testable import whack_a_mole

final class HoleGeometryTests: XCTestCase {

    private let rect = CGRect(x: 0, y: 0, width: 261, height: 107)

    func test_opening_sitsInsideTheMound_andAboveCentre() {
        let opening = HoleGeometry.opening(in: rect)

        XCTAssertTrue(rect.contains(opening))
        XCTAssertLessThan(opening.midY, rect.midY)
        XCTAssertEqual(opening.midX, rect.midX, accuracy: 0.001)
    }

    func test_pointOnEllipse_bottomIsAtHalfPi() {
        let bottom = HoleGeometry.point(onEllipse: rect, angle: .pi / 2)

        XCTAssertEqual(bottom.x, rect.midX, accuracy: 0.001)
        XCTAssertEqual(bottom.y, rect.maxY, accuracy: 0.001)
    }

    func test_lip_liesBelowTheOpeningsMiddle() {
        let lipTop = HoleGeometry.opening(in: rect).midY

        for point in HoleGeometry.lipPolygon(in: rect) {
            XCTAssertGreaterThanOrEqual(point.y, lipTop - 0.001)
            XCTAssertLessThanOrEqual(point.y, rect.maxY + 0.001)
        }
    }

    func test_lip_startsAndEndsOnTheMoundEdge_atLipHeight() {
        let points = HoleGeometry.lipPolygon(in: rect, samples: 10)
        let lipTop = HoleGeometry.opening(in: rect).midY
        let moundEdge = Array(points.prefix(11))

        XCTAssertEqual(moundEdge.first!.y, lipTop, accuracy: 0.001)
        XCTAssertEqual(moundEdge.last!.y, lipTop, accuracy: 0.001)
        XCTAssertLessThan(moundEdge.first!.x, moundEdge.last!.x)
        for point in moundEdge {
            let normalised = pow((point.x - rect.midX) / (rect.width / 2), 2) + pow((point.y - rect.midY) / (rect.height / 2), 2)
            XCTAssertEqual(normalised, 1, accuracy: 0.001)
        }
    }

    func test_lip_dipsThroughTheBottomOfTheMound() {
        let points = HoleGeometry.lipPolygon(in: rect, samples: 10)

        XCTAssertEqual(points.map(\.y).max()!, rect.maxY, accuracy: 0.001)
        XCTAssertEqual(points.count, 22)
    }

    func test_lip_isEmpty_forDegenerateInput() {
        XCTAssertTrue(HoleGeometry.lipPolygon(in: .zero).isEmpty)
        XCTAssertTrue(HoleGeometry.lipPolygon(in: rect, samples: 0).isEmpty)
    }

    func test_dirtPuffBlobs_fitInsideTheirFrame() {
        for blob in DirtPuffLayout.blobs {
            XCTAssertGreaterThanOrEqual(blob.x - blob.diameter / 2, -0.01)
            XCTAssertLessThanOrEqual(blob.x + blob.diameter / 2, 1.01)
            XCTAssertGreaterThan(blob.diameter, 0)
        }
    }
}
