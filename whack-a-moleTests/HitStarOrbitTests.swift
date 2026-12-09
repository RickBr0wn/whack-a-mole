import XCTest
@testable import whack_a_mole

final class HitStarOrbitTests: XCTestCase {

    func test_stars_lieOnTheEllipse() {
        for star in HitStarOrbit.stars(at: 0.37, radiusX: 30, radiusY: 7) {
            let onEllipse = pow(star.x / 30, 2) + pow(star.y / 7, 2)
            XCTAssertEqual(onEllipse, 1, accuracy: 1e-9)
        }
    }

    func test_stars_areEvenlySpaced() {
        let stars = HitStarOrbit.stars(at: 0, count: 4, radiusX: 10, radiusY: 10)

        XCTAssertEqual(stars.count, 4)
        XCTAssertEqual(stars[0].x, 10, accuracy: 1e-9)
        XCTAssertEqual(stars[1].y, 10, accuracy: 1e-9)
        XCTAssertEqual(stars[2].x, -10, accuracy: 1e-9)
        XCTAssertEqual(stars[3].y, -10, accuracy: 1e-9)
    }

    func test_stars_completeAnOrbitEachPeriod() {
        let start = HitStarOrbit.stars(at: 0.1, radiusX: 30, radiusY: 7)
        let later = HitStarOrbit.stars(at: 0.1 + HitStarOrbit.period, radiusX: 30, radiusY: 7)

        for (a, b) in zip(start, later) {
            XCTAssertEqual(a.x, b.x, accuracy: 1e-9)
            XCTAssertEqual(a.y, b.y, accuracy: 1e-9)
        }
    }

    func test_starsAtTheBack_areSmaller() {
        let stars = HitStarOrbit.stars(at: 0, count: 4, radiusX: 10, radiusY: 10)

        XCTAssertGreaterThan(stars[1].scale, stars[3].scale)
        XCTAssertEqual(stars[1].scale, 1, accuracy: 1e-9)
    }

    func test_noStars_whenCountIsZero() {
        XCTAssertTrue(HitStarOrbit.stars(at: 0, count: 0, radiusX: 1, radiusY: 1).isEmpty)
    }
}
