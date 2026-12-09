import SwiftUI
import XCTest
@testable import whack_a_mole

@MainActor
final class AppIconTests: XCTestCase {

    func test_everyVariant_rendersAt1024_withNoAlpha() throws {
        for variant in AppIconVariant.allCases {
            let image = try XCTUnwrap(AppIconExporter.render(variant), "\(variant)")

            XCTAssertEqual(image.width, 1024, "\(variant)")
            XCTAssertEqual(image.height, 1024, "\(variant)")
            XCTAssertTrue([.none, .noneSkipLast, .noneSkipFirst].contains(image.alphaInfo), "\(variant): the App Store rejects icons with alpha")
        }
    }

    func test_theVariants_lookDifferent() throws {
        let data = try AppIconVariant.allCases.map { try XCTUnwrap(AppIconExporter.render($0).flatMap(AppIconExporter.pngData)) }

        XCTAssertEqual(Set(data).count, 3)
    }

    func test_fileNames_matchTheAssetCatalog() {
        XCTAssertEqual(AppIconVariant.allCases.map(\.fileName), ["AppIcon-light.png", "AppIcon-dark.png", "AppIcon-tinted.png"])
    }

    func test_rays_alternateWithGaps() {
        let rays = RaysShape(count: 4).path(in: CGRect(x: 0, y: 0, width: 100, height: 100))
        let centre = CGPoint(x: 50, y: 50)
        let inRay = CGPoint(x: centre.x + 30 * cos(.pi / 8), y: centre.y + 30 * sin(.pi / 8))
        let inGap = CGPoint(x: centre.x + 30 * cos(3 * .pi / 8), y: centre.y + 30 * sin(3 * .pi / 8))

        XCTAssertTrue(rays.contains(inRay))
        XCTAssertFalse(rays.contains(inGap))
    }
}
