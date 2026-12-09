import XCTest
@testable import whack_a_mole

final class LoadingBarLayoutTests: XCTestCase {

    func test_moleRidesTheTipOfTheFill_midway() {
        XCTAssertEqual(LoadingBarLayout.moleCentreX(progress: 0.5, trackWidth: 300, moleWidth: 60), 150)
    }

    func test_moleNeverHangsOffEitherEnd() {
        XCTAssertEqual(LoadingBarLayout.moleCentreX(progress: 0, trackWidth: 300, moleWidth: 60), 30)
        XCTAssertEqual(LoadingBarLayout.moleCentreX(progress: 1, trackWidth: 300, moleWidth: 60), 270)
    }

    func test_outOfRangeProgress_isClamped() {
        XCTAssertEqual(LoadingBarLayout.moleCentreX(progress: -1, trackWidth: 300, moleWidth: 60), 30)
        XCTAssertEqual(LoadingBarLayout.moleCentreX(progress: 2, trackWidth: 300, moleWidth: 60), 270)
    }
}
