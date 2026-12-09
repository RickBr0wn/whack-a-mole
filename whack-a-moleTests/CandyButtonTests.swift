import XCTest
@testable import whack_a_mole

final class CandyButtonTests: XCTestCase {

    func test_darkened_movesTowardsBlack() {
        let color = RGBColor(red: 1, green: 0.5, blue: 0.2)

        let darker = color.darkened(by: 0.5)

        XCTAssertEqual(darker, RGBColor(red: 0.5, green: 0.25, blue: 0.1))
    }

    func test_darkened_clampsAmount() {
        let color = RGBColor(red: 1, green: 1, blue: 1)

        XCTAssertEqual(color.darkened(by: 2), RGBColor(red: 0, green: 0, blue: 0))
        XCTAssertEqual(color.darkened(by: -1), color)
    }

    func test_everyVariant_hasDepthDarkerThanFace() {
        for variant in CandyButtonVariant.allCases {
            XCTAssertLessThan(variant.depth.relativeLuminance, variant.fill.relativeLuminance, "\(variant)")
        }
    }

    func test_everyVariant_isDistinct() {
        let fills = CandyButtonVariant.allCases.map(\.fill)

        XCTAssertEqual(fills.count, 3)
        XCTAssertNotEqual(fills[0], fills[1])
        XCTAssertNotEqual(fills[1], fills[2])
    }

    func test_labelOutline_contrastsStronglyWithEveryFace() {
        for variant in CandyButtonVariant.allCases {
            XCTAssertGreaterThanOrEqual(Palette.outline.contrastRatio(with: variant.fill), 3, "\(variant)")
        }
    }

    func test_largeSize_isBiggerThanRegular() {
        XCTAssertGreaterThan(CandyButtonSize.large.fontSize, CandyButtonSize.regular.fontSize)
        XCTAssertGreaterThan(CandyButtonSize.large.depth, CandyButtonSize.regular.depth)
        XCTAssertGreaterThan(CandyButtonSize.large.minWidth, CandyButtonSize.regular.minWidth)
    }
}
