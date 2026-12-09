import XCTest
@testable import whack_a_mole

final class SceneryLayoutTests: XCTestCase {

    func test_bunting_hangsFromBothEdges_andSagsMostInTheMiddle() {
        XCTAssertEqual(BuntingLayout.sagY(atX: 0, width: 400, sag: 30), 0)
        XCTAssertEqual(BuntingLayout.sagY(atX: 400, width: 400, sag: 30), 0)
        XCTAssertEqual(BuntingLayout.sagY(atX: 200, width: 400, sag: 30), 30, accuracy: 0.001)
    }

    func test_buntingFlags_areEvenlySpaced_insideTheEdges() {
        let flags = BuntingLayout.flags(width: 500, sag: 20, count: 4)

        XCTAssertEqual(flags.map(\.x), [100, 200, 300, 400])
    }

    func test_buntingFlags_tiltWithTheString_flatInTheMiddle() {
        let flags = BuntingLayout.flags(width: 400, sag: 40, count: 3)

        XCTAssertGreaterThan(flags[0].angle, 0)
        XCTAssertEqual(flags[1].angle, 0, accuracy: 1e-9)
        XCTAssertLessThan(flags[2].angle, 0)
        XCTAssertEqual(flags[0].angle, -flags[2].angle, accuracy: 1e-9)
    }

    func test_buntingFlags_noneForBadInput() {
        XCTAssertTrue(BuntingLayout.flags(width: 400, sag: 10, count: 0).isEmpty)
        XCTAssertTrue(BuntingLayout.flags(width: 0, sag: 10, count: 5).isEmpty)
    }

    func test_cloud_startsAtItsStartX_andDriftsRight() {
        XCTAssertEqual(CloudDrift.x(at: 0, startX: 100, speed: 10, sceneWidth: 800, cloudWidth: 50), 100, accuracy: 0.001)
        XCTAssertEqual(CloudDrift.x(at: 3, startX: 100, speed: 10, sceneWidth: 800, cloudWidth: 50), 130, accuracy: 0.001)
    }

    func test_cloud_wrapsToTheLeft_onceFullyOffTheRight() {
        let x = CloudDrift.x(at: 10, startX: 780, speed: 10, sceneWidth: 800, cloudWidth: 50)

        XCTAssertEqual(x, -20, accuracy: 0.001)
    }

    func test_cloud_alwaysStaysOnItsTrack() {
        for second in stride(from: 0.0, through: 500, by: 7.3) {
            let x = CloudDrift.x(at: second, startX: 300, speed: 9, sceneWidth: 800, cloudWidth: 60)
            XCTAssertGreaterThanOrEqual(x, -60)
            XCTAssertLessThan(x, 860)
        }
    }
}
