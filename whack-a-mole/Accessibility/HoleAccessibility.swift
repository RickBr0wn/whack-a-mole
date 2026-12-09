import Foundation

/// What VoiceOver says about the board: where a hole is, and what's in it.
nonisolated enum HoleAccessibility {
    /// What can be in a hole, as far as a listener needs to know.
    enum Occupant: Equatable, Sendable {
        case empty
        case mole(MoleVariant, isCracked: Bool, isHit: Bool)
        case bomb
        case king(hitsRemaining: Int)
    }

    /// "top left", "centre", "bottom far right". Rows and columns are named
    /// from the player's view; the middle of an odd grid is just "centre".
    static func place(of position: GridPosition, columns: Int, rows: Int) -> String {
        let row = rowName(position.row, of: rows)
        let column = columnName(position.column, of: columns)
        switch (row, column) {
        case ("middle", "centre"): return "centre"
        case (let row, "centre"): return "\(row) centre"
        case ("middle", let column): return "middle \(column)"
        default: return "\(row) \(column)"
        }
    }

    static func describe(_ occupant: Occupant) -> String {
        switch occupant {
        case .empty: "Empty hole"
        case .mole(_, _, isHit: true): "Whacked mole"
        case .mole(.plain, _, _): "Mole"
        case .mole(.helmet, isCracked: true, _): "Helmet mole, helmet cracked"
        case .mole(.helmet, isCracked: false, _): "Helmet mole, needs two hits"
        case .mole(.golden, _, _): "Golden mole"
        case .mole(.ice, _, _): "Ice mole"
        case .bomb: "Bomb, don't tap"
        case .king(let hits): "King Mole, \(hits) \(hits == 1 ? "hit" : "hits") left"
        }
    }

    /// The hole's VoiceOver label, occupant first because that's what decides
    /// whether to tap.
    static func label(for occupant: Occupant, at position: GridPosition, columns: Int, rows: Int) -> String {
        "\(describe(occupant)), \(place(of: position, columns: columns, rows: rows))"
    }

    /// The spoken hint when something new appears, or nil for events a
    /// listener doesn't need interrupting for.
    static func hint(for event: GameEvent, columns: Int, rows: Int) -> String? {
        switch event {
        case .spawned(_, let kind, let position):
            let what = switch kind {
            case .mole: "Mole"
            case .hatMole: "Helmet mole"
            case .goldenMole: "Golden mole"
            case .iceMole: "Ice mole"
            case .bomb: "Bomb"
            }
            return "\(what), \(place(of: position, columns: columns, rows: rows))"
        case .bossAppeared(let position, _), .bossHopped(_, let position):
            return "King Mole, \(place(of: position, columns: columns, rows: rows))"
        case .cracked, .hit, .escaped, .bombHit, .heartLost, .perfect, .emptyTap, .comboChanged, .levelUp,
             .roundEnded, .feverStarted, .feverEnded, .bossHit, .bossDefeated, .bossEscaped:
            return nil
        }
    }

    private static func rowName(_ row: Int, of rows: Int) -> String {
        if row == 0 { return "top" }
        if row == rows - 1 { return "bottom" }
        return "middle"
    }

    private static func columnName(_ column: Int, of columns: Int) -> String {
        switch (columns, column) {
        case (_, 0) where columns <= 3: "left"
        case (_, let c) where c == columns - 1 && columns <= 3: "right"
        case (3, 1): "centre"
        case (4, 0): "far left"
        case (4, 1): "left"
        case (4, 2): "right"
        case (4, 3): "far right"
        default: "column \(column + 1)"
        }
    }
}

/// A line for VoiceOver to speak; the id makes repeats of the same text
/// still count as new.
nonisolated struct SpokenHint: Equatable, Sendable {
    let id = UUID()
    let text: String
}
