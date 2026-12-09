import XCTest
@testable import whack_a_mole

final class IconGeometryTests: XCTestCase {

    private let rect = CGRect(x: 0, y: 0, width: 100, height: 100)

    func test_starVertices_alternateOuterAndInnerRadius() {
        let vertices = IconGeometry.starVertices(in: rect, points: 5, innerRatio: 0.5)
        let centre = CGPoint(x: 50, y: 50)

        XCTAssertEqual(vertices.count, 10)
        for (index, vertex) in vertices.enumerated() {
            let distance = hypot(vertex.x - centre.x, vertex.y - centre.y)
            XCTAssertEqual(distance, index.isMultiple(of: 2) ? 50 : 25, accuracy: 0.001)
        }
    }

    func test_starVertices_firstPointIsAtTheTop() {
        let top = IconGeometry.starVertices(in: rect, points: 5, innerRatio: 0.5)[0]

        XCTAssertEqual(top.x, 50, accuracy: 0.001)
        XCTAssertEqual(top.y, 0, accuracy: 0.001)
    }

    func test_starVertices_needAtLeastThreePoints() {
        XCTAssertTrue(IconGeometry.starVertices(in: rect, points: 2, innerRatio: 0.5).isEmpty)
    }

    func test_gearVertices_fourPerTooth_withinRadii() {
        let vertices = IconGeometry.gearVertices(in: rect, teeth: 8, toothDepth: 0.2)
        let centre = CGPoint(x: 50, y: 50)

        XCTAssertEqual(vertices.count, 32)
        for vertex in vertices {
            let distance = hypot(vertex.x - centre.x, vertex.y - centre.y)
            XCTAssertTrue(distance >= 39.999 && distance <= 50.001)
        }
    }

    func test_polygon_closesAPathThroughEveryVertex() {
        let path = IconGeometry.polygon([CGPoint(x: 0, y: 0), CGPoint(x: 10, y: 0), CGPoint(x: 0, y: 10)])

        XCTAssertEqual(path.boundingRect, CGRect(x: 0, y: 0, width: 10, height: 10))
        XCTAssertTrue(IconGeometry.polygon([]).isEmpty)
    }

    func test_everyIcon_hasAnAccessibilityLabel() {
        for icon in CarnivalIcon.allCases {
            XCTAssertFalse(icon.accessibilityLabel.isEmpty, "\(icon)")
        }
        XCTAssertEqual(Set(CarnivalIcon.allCases.map(\.accessibilityLabel)).count, CarnivalIcon.allCases.count)
    }
}
