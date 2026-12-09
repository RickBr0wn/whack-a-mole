import XCTest
@testable import whack_a_mole

final class SignPanelLayoutTests: XCTestCase {

    func test_plankSeams_splitHeightIntoEvenPlanks() {
        let seams = SignPanelLayout.plankSeams(height: 102, preferredPlankHeight: 34)

        XCTAssertEqual(seams, [34, 68])
    }

    func test_plankSeams_roundToNearestPlankCount() {
        let seams = SignPanelLayout.plankSeams(height: 100, preferredPlankHeight: 34)

        XCTAssertEqual(seams.count, 2)
        XCTAssertEqual(seams[0], 100.0 / 3, accuracy: 0.001)
    }

    func test_plankSeams_shortPanel_hasNoSeams() {
        XCTAssertTrue(SignPanelLayout.plankSeams(height: 20, preferredPlankHeight: 34).isEmpty)
    }

    func test_plankSeams_invalidInput_hasNoSeams() {
        XCTAssertTrue(SignPanelLayout.plankSeams(height: 0).isEmpty)
        XCTAssertTrue(SignPanelLayout.plankSeams(height: 100, preferredPlankHeight: 0).isEmpty)
    }

    func test_nailCentres_sitInEachCorner() {
        let nails = SignPanelLayout.nailCentres(in: CGSize(width: 200, height: 100), inset: 10)

        XCTAssertEqual(nails, [
            CGPoint(x: 10, y: 10), CGPoint(x: 190, y: 10),
            CGPoint(x: 10, y: 90), CGPoint(x: 190, y: 90),
        ])
    }

    func test_nailCentres_tooSmall_hasNoNails() {
        XCTAssertTrue(SignPanelLayout.nailCentres(in: CGSize(width: 20, height: 20), inset: 14).isEmpty)
    }
}
