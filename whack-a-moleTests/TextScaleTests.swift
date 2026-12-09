import SwiftUI
import XCTest
@testable import whack_a_mole

final class TextScaleTests: XCTestCase {

    func test_theDefaultSize_andSmaller_keepTheDesignSize() {
        for size in [DynamicTypeSize.xSmall, .small, .medium, .large] {
            XCTAssertEqual(TextScale.factor(for: size, cap: TextScale.menuCap), 1, "\(size)")
        }
    }

    func test_largerSizes_growSteadily() {
        let sizes = DynamicTypeSize.allCases.filter { $0 >= .large }
        let factors = sizes.map(TextScale.multiplier(for:))

        XCTAssertEqual(factors, factors.sorted())
        XCTAssertEqual(Set(factors).count, factors.count)
    }

    func test_menus_growUpToTheLargestStandardSize() {
        XCTAssertEqual(TextScale.factor(for: .xxLarge, cap: TextScale.menuCap), 1.2)
        XCTAssertEqual(TextScale.factor(for: .accessibility5, cap: TextScale.menuCap), 1.3)
    }

    func test_theHUD_growsOnlyALittle() {
        XCTAssertEqual(TextScale.factor(for: .accessibility5, cap: TextScale.hudCap), 1.1)
        XCTAssertEqual(TextScale.factor(for: .xLarge, cap: TextScale.hudCap), 1.1)
    }
}

/// Every text colour on the background it's drawn on, against WCAG AA (4.5:1).
/// Outlined CarnivalText is read against its dark outline, not the panel.
final class TextContrastTests: XCTestCase {

    private func composite(_ color: RGBColor, opacity: Double, over background: RGBColor) -> RGBColor {
        RGBColor(
            red: color.red * opacity + background.red * (1 - opacity),
            green: color.green * opacity + background.green * (1 - opacity),
            blue: color.blue * opacity + background.blue * (1 - opacity)
        )
    }

    func test_outlinedText_fills_passAgainstTheOutline() {
        for (name, fill) in [("cream", Palette.cream), ("gold", Palette.gold), ("mustard", Palette.mustard), ("warningText", Palette.warningText)] {
            XCTAssertGreaterThanOrEqual(fill.contrastRatio(with: Palette.outline), 4.5, name)
        }
        for opacity in [0.75, 0.8, 0.85] {
            let faded = composite(Palette.cream, opacity: opacity, over: Palette.outline)
            XCTAssertGreaterThanOrEqual(faded.contrastRatio(with: Palette.outline), 4.5, "cream at \(opacity)")
        }
    }

    func test_tentRed_isTooDarkForText_whichIsWhyWarningTextExists() {
        XCTAssertLessThan(Palette.tentRed.contrastRatio(with: Palette.outline), 4.5)
    }

    func test_plainCreamText_passesOnTheWoodItSitsOn() {
        XCTAssertGreaterThanOrEqual(Palette.cream.contrastRatio(with: Palette.woodText), 4.5, "unlocked plaques and the toast")
        let lockedDetail = composite(Palette.cream, opacity: 0.75, over: Palette.woodDark)
        XCTAssertGreaterThanOrEqual(lockedDetail.contrastRatio(with: Palette.woodDark), 4.5, "locked plaques")
    }

    func test_plainCreamText_wouldFailOnLightWood() {
        XCTAssertLessThan(Palette.cream.contrastRatio(with: Palette.wood), 4.5)
    }
}

final class FitScaleTests: XCTestCase {

    func test_contentThatFits_isLeftAlone() {
        XCTAssertEqual(FitScale.scale(natural: CGSize(width: 100, height: 50), available: CGSize(width: 300, height: 300)), 1)
    }

    func test_tooTall_shrinksToTheHeight() {
        XCTAssertEqual(FitScale.scale(natural: CGSize(width: 100, height: 400), available: CGSize(width: 300, height: 300)), 0.75)
    }

    func test_tooWideAndTooTall_shrinksByTheTighterSide() {
        XCTAssertEqual(FitScale.scale(natural: CGSize(width: 600, height: 400), available: CGSize(width: 300, height: 300)), 0.5)
    }

    func test_unmeasuredContent_isNotScaledToNothing() {
        XCTAssertEqual(FitScale.scale(natural: .zero, available: CGSize(width: 300, height: 300)), 1)
    }
}
