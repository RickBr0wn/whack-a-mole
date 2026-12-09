import XCTest
@testable import whack_a_mole

final class MenuMoleShowTests: XCTestCase {

    func test_rise_staysBetweenHiddenAndFullyUp() {
        for hole in 0..<MenuMoleShow.holeCount {
            for time in stride(from: 0.0, to: 20.0, by: 0.07) {
                XCTAssertTrue((0...1).contains(MenuMoleShow.rise(hole: hole, at: time)))
            }
        }
    }

    func test_eachHole_spendsTimeBothHiddenAndUp() {
        for hole in 0..<MenuMoleShow.holeCount {
            let samples = stride(from: 0.0, to: MenuMoleShow.period, by: 0.01).map { MenuMoleShow.rise(hole: hole, at: $0) }
            XCTAssertTrue(samples.contains(0))
            XCTAssertTrue(samples.contains(1))
        }
    }

    func test_holes_doNotMoveInStep() {
        let time = 1.234
        let rises = (0..<MenuMoleShow.holeCount).map { MenuMoleShow.rise(hole: $0, at: time) }
        let phasesDiffer = Set(MenuMoleShow.phases).count == MenuMoleShow.phases.count
        XCTAssertTrue(phasesDiffer)
        XCTAssertEqual(MenuMoleShow.phases.count, MenuMoleShow.holeCount)
        XCTAssertFalse(rises.allSatisfy { $0 == rises[0] && $0 > 0 })
    }

    func test_neverMoreThanTwoMolesUpAtOnce_soItNeverGetsBusy() {
        for time in stride(from: 0.0, to: 30.0, by: 0.05) {
            let up = (0..<MenuMoleShow.holeCount).filter { MenuMoleShow.rise(hole: $0, at: time) > 0 }.count
            XCTAssertLessThanOrEqual(up, 2, "at \(time)")
        }
    }

    func test_lineup_showsOffEverySpecialMole_overTime() {
        var seen: Set<MoleVariant> = []
        for time in stride(from: 0.0, to: MenuMoleShow.period * 12, by: MenuMoleShow.period / 4) {
            for hole in 0..<MenuMoleShow.holeCount {
                seen.insert(MenuMoleShow.variant(hole: hole, at: time))
            }
        }
        XCTAssertEqual(seen, Set(MoleVariant.allCases))
    }

    func test_variant_staysTheSame_whileAMoleIsUp() {
        let hole = 1
        let upTimes = stride(from: 0.0, to: MenuMoleShow.period * 2, by: 0.01).filter { MenuMoleShow.rise(hole: hole, at: $0) == 1 }
        let firstStretch = upTimes.prefix { $0 < upTimes[0] + MenuMoleShow.period * 0.3 }
        let variants = Set(firstStretch.map { MenuMoleShow.variant(hole: hole, at: $0) })
        XCTAssertEqual(variants.count, 1)
    }
}

final class TitleSignBulbsTests: XCTestCase {

    func test_bulbs_ringTheSign_insideItsBounds() {
        let points = TitleSignBulbs.positions(width: 340, height: 170, inset: 8, spacing: 25)

        XCTAssertGreaterThan(points.count, 20)
        for point in points {
            XCTAssertTrue((0...340).contains(point.x))
            XCTAssertTrue((0...170).contains(point.y))
        }
    }

    func test_bulbs_runAlongAllFourEdges() {
        let points = TitleSignBulbs.positions(width: 340, height: 170, inset: 8, spacing: 25)

        XCTAssertTrue(points.contains { $0.y == 8 })
        XCTAssertTrue(points.contains { $0.y == 162 })
        XCTAssertTrue(points.contains { $0.x == 8 })
        XCTAssertTrue(points.contains { $0.x == 332 })
    }
}

final class VariantHeadgearTests: XCTestCase {

    func test_eachVariant_hasItsOwnHeadgear() {
        XCTAssertEqual(MoleViewModel.headgear(for: .plain), .hardHat)
        XCTAssertEqual(MoleViewModel.headgear(for: .helmet), .armyHelmet(dented: false))
        XCTAssertEqual(MoleViewModel.headgear(for: .helmet, dented: true), .armyHelmet(dented: true))
        XCTAssertEqual(MoleViewModel.headgear(for: .golden), MoleHeadgear.none)
        XCTAssertEqual(MoleViewModel.headgear(for: .ice), .snowCap)
    }
}
