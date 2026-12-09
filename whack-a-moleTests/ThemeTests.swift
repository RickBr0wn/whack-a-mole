import XCTest
@testable import whack_a_mole

final class ThemeTests: XCTestCase {

    func test_hex_parsesWithAndWithoutHash() {
        XCTAssertEqual(RGBColor(hex: "#FF8000"), RGBColor(hex: "FF8000"))
    }

    func test_hex_parsesChannels() throws {
        let color = try XCTUnwrap(RGBColor(hex: "#FF8000"))

        XCTAssertEqual(color.red, 1, accuracy: 0.001)
        XCTAssertEqual(color.green, 128.0 / 255, accuracy: 0.001)
        XCTAssertEqual(color.blue, 0, accuracy: 0.001)
    }

    func test_hex_rejectsMalformedInput() {
        XCTAssertNil(RGBColor(hex: "#FFF"))
        XCTAssertNil(RGBColor(hex: "#GG0000"))
        XCTAssertNil(RGBColor(hex: ""))
    }

    func test_contrastRatio_blackOnWhite_is21() {
        let black = RGBColor(red: 0, green: 0, blue: 0)
        let white = RGBColor(red: 1, green: 1, blue: 1)

        XCTAssertEqual(black.contrastRatio(with: white), 21, accuracy: 0.01)
    }

    func test_contrastRatio_isSymmetric() {
        XCTAssertEqual(
            Palette.cream.contrastRatio(with: Palette.outline),
            Palette.outline.contrastRatio(with: Palette.cream),
            accuracy: 0.0001
        )
    }

    func test_palette_hasSeventeenUniqueColours() {
        XCTAssertEqual(Palette.all.count, 17)
        XCTAssertEqual(Set(Palette.all.map(\.name)).count, 17)
    }

    func test_primaryTextPairs_meetWCAG_AA() {
        let pairs: [(RGBColor, RGBColor)] = [
            (Palette.outline, Palette.cream),
            (Palette.outline, Palette.mustard),
            (Palette.cream, Palette.woodDark),
            (Palette.outline, Palette.sky),
        ]
        for (text, background) in pairs {
            XCTAssertGreaterThanOrEqual(text.contrastRatio(with: background), 4.5)
        }
    }
}

final class OutlineGeometryTests: XCTestCase {

    func test_offsets_areEvenlySpacedOnTheCircle() {
        let offsets = OutlineGeometry.offsets(radius: 3, count: 8)

        XCTAssertEqual(offsets.count, 8)
        for offset in offsets {
            XCTAssertEqual(hypot(offset.width, offset.height), 3, accuracy: 0.0001)
        }
        XCTAssertEqual(offsets[0].width, 3, accuracy: 0.0001)
        XCTAssertEqual(offsets[2].height, 3, accuracy: 0.0001)
    }

    func test_offsets_areEmpty_forZeroRadiusOrCount() {
        XCTAssertTrue(OutlineGeometry.offsets(radius: 0, count: 8).isEmpty)
        XCTAssertTrue(OutlineGeometry.offsets(radius: 3, count: 0).isEmpty)
    }

    func test_sampleCount_growsWithRadius_withAMinimumOfEight() {
        XCTAssertEqual(OutlineGeometry.sampleCount(forRadius: 1), 8)
        XCTAssertGreaterThan(OutlineGeometry.sampleCount(forRadius: 5), OutlineGeometry.sampleCount(forRadius: 3))
    }
}
