import XCTest
@testable import whack_a_mole

final class ComicPopDirectorTests: XCTestCase {

    private let spot = GridPosition(column: 2, row: 0)

    private func hit(points: Int = 100) -> GameEvent {
        .hit(id: UUID(), kind: .mole, position: spot, points: points)
    }

    func test_hit_shoutsAHitWord_andCarriesItsPoints() {
        var director = ComicPopDirector()

        let pop = director.pop(for: hit(points: 300))

        XCTAssertEqual(pop?.position, spot)
        XCTAssertEqual(pop?.word, .pow)
        XCTAssertEqual(pop?.points, 300)
    }

    func test_consecutiveHits_cycleThroughTheHitWords() {
        var director = ComicPopDirector()

        let words = (0..<(ComicWord.hitWords.count + 1)).compactMap { _ in director.pop(for: hit())?.word }

        XCTAssertEqual(words, ComicWord.hitWords + [ComicWord.hitWords[0]])
    }

    func test_crack_miss_andBomb_haveTheirOwnWords_withoutPoints() {
        var director = ComicPopDirector()

        let crack = director.pop(for: .cracked(id: UUID(), position: spot))
        let miss = director.pop(for: .emptyTap(position: spot))
        let bomb = director.pop(for: .bombHit(id: UUID(), position: spot))

        XCTAssertEqual(crack?.word, .clank)
        XCTAssertEqual(miss?.word, .miss)
        XCTAssertEqual(bomb?.word, .boom)
        XCTAssertNil(crack?.points)
        XCTAssertNil(miss?.points)
        XCTAssertNil(bomb?.points)
    }

    func test_perfect_shoutsPerfect_withTheHitsPointsPlusTheBonus() {
        var director = ComicPopDirector()
        let id = UUID()

        _ = director.pop(for: .hit(id: id, kind: .mole, position: spot, points: 200))
        let pop = director.pop(for: .perfect(id: id, position: spot, bonus: 50))

        XCTAssertEqual(pop?.word, .perfect)
        XCTAssertEqual(pop?.points, 250)
        XCTAssertEqual(pop?.position, spot)
    }

    func test_nonImpactEvents_makeNoPop() {
        var director = ComicPopDirector()

        XCTAssertNil(director.pop(for: .levelUp(level: 2)))
        XCTAssertNil(director.pop(for: .comboChanged(from: 2, to: 0)))
        XCTAssertNil(director.pop(for: .escaped(id: UUID(), kind: .mole, position: spot)))
        XCTAssertEqual(director.hitCount, 0)
    }

    func test_misses_doNotAdvanceTheHitWordCycle() {
        var director = ComicPopDirector()

        _ = director.pop(for: .emptyTap(position: spot))
        let first = director.pop(for: hit())

        XCTAssertEqual(first?.word, ComicWord.hitWords[0])
    }

    func test_tilt_alternatesSides() {
        var director = ComicPopDirector()

        let tilts = (0..<4).compactMap { _ in director.pop(for: .emptyTap(position: spot))?.tilt }

        XCTAssertLessThan(tilts[0], 0)
        XCTAssertGreaterThan(tilts[1], 0)
        XCTAssertEqual(tilts[0], tilts[2])
        XCTAssertEqual(tilts[1], tilts[3])
    }
}

final class ComicWordTests: XCTestCase {

    func test_onlyMiss_isQuiet() {
        XCTAssertEqual(ComicWord.allCases.filter { !$0.isLoud }, [.miss])
    }

    func test_knockout_isBiggest_boomLeadsTheEverydayWords_andMiss_isSmallest() {
        let scales = ComicWord.allCases.map(\.scale)
        let everyday = ComicWord.allCases.filter { $0 != .king && $0 != .knockout }.map(\.scale)

        XCTAssertEqual(ComicWord.knockout.scale, scales.max())
        XCTAssertEqual(ComicWord.boom.scale, everyday.max())
        XCTAssertEqual(ComicWord.miss.scale, scales.min())
    }
}

final class BurstGeometryTests: XCTestCase {

    private let rect = CGRect(x: 0, y: 0, width: 200, height: 100)

    func test_vertices_alternateSpikeAndValley() {
        let vertices = BurstGeometry.vertices(in: rect, spikes: 10, innerRatio: 0.7)

        XCTAssertEqual(vertices.count, 20)
    }

    func test_firstSpike_pointsStraightUp_toTheTopEdge() {
        let vertices = BurstGeometry.vertices(in: rect, spikes: 10, innerRatio: 0.7)

        XCTAssertEqual(vertices[0].x, 100, accuracy: 0.001)
        XCTAssertEqual(vertices[0].y, 0, accuracy: 0.001)
    }

    func test_allVertices_stayInsideTheRect() {
        let vertices = BurstGeometry.vertices(in: rect, spikes: 12, innerRatio: 0.7)

        for vertex in vertices {
            XCTAssertTrue(rect.insetBy(dx: -0.001, dy: -0.001).contains(vertex), "\(vertex)")
        }
    }

    func test_valleys_sitAtTheInnerRatio() {
        let vertices = BurstGeometry.vertices(in: rect, spikes: 12, innerRatio: 0.6)
        let valley = vertices[1]
        let dx = (valley.x - 100) / 100
        let dy = (valley.y - 50) / 50

        XCTAssertEqual((dx * dx + dy * dy).squareRoot(), 0.6, accuracy: 0.001)
    }

    func test_tooFewSpikes_givesNoVertices() {
        XCTAssertTrue(BurstGeometry.vertices(in: rect, spikes: 2, innerRatio: 0.7).isEmpty)
    }
}
