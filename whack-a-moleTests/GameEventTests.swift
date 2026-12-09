import XCTest
@testable import whack_a_mole

@MainActor
final class GameEventTests: XCTestCase {

    private let position = GridPosition(column: 2, row: 1)
    private let id = UUID()

    func test_position_isReported_forBoardEvents() {
        let events: [GameEvent] = [
            .spawned(id: id, kind: .mole, position: position),
            .cracked(id: id, position: position),
            .hit(id: id, kind: .hatMole, position: position, points: 200),
            .escaped(id: id, kind: .mole, position: position),
            .bombHit(id: id, position: position),
            .emptyTap(position: position),
        ]

        for event in events {
            XCTAssertEqual(event.position, position, "\(event)")
        }
    }

    func test_position_isNil_forGlobalEvents() {
        XCTAssertNil(GameEvent.comboChanged(from: 1, to: 2).position)
        XCTAssertNil(GameEvent.levelUp(level: 2).position)
        XCTAssertNil(GameEvent.roundEnded(finalScore: 900).position)
        XCTAssertNil(GameEvent.heartLost(remaining: 2).position)
        XCTAssertEqual(GameEvent.perfect(id: UUID(), position: GridPosition(column: 1, row: 2), bonus: 50).position, GridPosition(column: 1, row: 2))
    }

    func test_isComboBreak_isTrue_whenComboDropsToZero() {
        XCTAssertTrue(GameEvent.comboChanged(from: 4, to: 0).isComboBreak)
    }

    func test_isComboBreak_isFalse_whenComboGrows() {
        XCTAssertFalse(GameEvent.comboChanged(from: 0, to: 1).isComboBreak)
    }

    func test_isComboBreak_isFalse_forOtherEvents() {
        XCTAssertFalse(GameEvent.emptyTap(position: position).isComboBreak)
    }

    func test_equality_comparesAssociatedValues() {
        XCTAssertEqual(GameEvent.levelUp(level: 3), GameEvent.levelUp(level: 3))
        XCTAssertNotEqual(GameEvent.levelUp(level: 3), GameEvent.levelUp(level: 4))
    }
}
