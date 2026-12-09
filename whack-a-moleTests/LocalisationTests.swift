import XCTest
@testable import whack_a_mole

final class LocalisationTests: XCTestCase {
    private let languages = ["es", "fr"]

    private func bundle(_ language: String) throws -> Bundle {
        let path = try XCTUnwrap(Bundle.main.path(forResource: language, ofType: "lproj"), "\(language).lproj is missing from the app")
        return try XCTUnwrap(Bundle(path: path))
    }

    private func table(_ language: String) throws -> [String: String] {
        let url = try XCTUnwrap(bundle(language).url(forResource: "Localizable", withExtension: "strings"))
        return try XCTUnwrap(NSDictionary(contentsOf: url) as? [String: String])
    }

    private func specifiers(_ text: String) -> [String] {
        let regex = /%(?:\d\$)?(lld|@)/
        return text.matches(of: regex).map { String($0.output.1) }.sorted()
    }

    func test_spanishAndFrench_translateTheSameKeys() throws {
        let spanish = try Set(table("es").keys)

        XCTAssertGreaterThan(spanish.count, 150)
        XCTAssertEqual(try Set(table("fr").keys), spanish)
    }

    func test_translations_keepTheirPlaceholders() throws {
        for language in languages {
            for (key, value) in try table(language) {
                XCTAssertEqual(specifiers(value), specifiers(key), "\(language): \(key) → \(value)")
            }
        }
    }

    func test_spanish_translatesTheHUD() throws {
        let spanish = try bundle("es")

        XCTAssertEqual(spanish.localizedString(forKey: "SCORE", value: nil, table: nil), "PUNTOS")
    }

    func test_plurals_pickTheSingularForOne() throws {
        for (language, one, many) in [("en", "1 coin", "3 coins"), ("es", "1 moneda", "3 monedas"), ("fr", "1 pièce", "3 pièces")] {
            let format = try bundle(language).localizedString(forKey: "%lld coins", value: nil, table: nil)
            let locale = Locale(identifier: language)

            XCTAssertEqual(String(format: format, locale: locale, 1), one)
            XCTAssertEqual(String(format: format, locale: locale, 3), many)
        }
    }

    func test_sentenceCased_lowersAllButTheFirstLetter() {
        XCTAssertEqual("TIME'S UP!".sentenceCased, "Time's up!")
        XCTAssertEqual("¡SE ACABÓ!".sentenceCased, "¡Se acabó!")
        XCTAssertEqual("".sentenceCased, "")
    }

    func test_holePlaces_areWholePhrases() {
        XCTAssertEqual(HoleAccessibility.place(of: GridPosition(column: 0, row: 0), columns: 3, rows: 3), "top left")
        XCTAssertEqual(HoleAccessibility.place(of: GridPosition(column: 1, row: 1), columns: 3, rows: 3), "centre")
        XCTAssertEqual(HoleAccessibility.place(of: GridPosition(column: 3, row: 2), columns: 4, rows: 3), "bottom far right")
        XCTAssertEqual(HoleAccessibility.place(of: GridPosition(column: 2, row: 1), columns: 5, rows: 3), "row 2, column 3")
    }

    func test_bossLabel_isSingularForOneHit() {
        XCTAssertEqual(HoleAccessibility.describe(.king(hitsRemaining: 1)), "King Mole, 1 hit left")
        XCTAssertEqual(HoleAccessibility.describe(.king(hitsRemaining: 3)), "King Mole, 3 hits left")
    }
}
