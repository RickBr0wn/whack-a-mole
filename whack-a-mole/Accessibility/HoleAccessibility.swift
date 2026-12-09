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

    /// "top left", "centre", "bottom far right", named from the player's view.
    /// Each whole phrase is one translation, because word order differs by
    /// language ("arriba a la izquierda", "en haut à gauche").
    static func place(of position: GridPosition, columns: Int, rows: Int) -> String {
        let row = Row(position.row, of: rows)
        switch (row, Column(position.column, of: columns)) {
        case (.top, .farLeft): return String(localized: "top far left")
        case (.top, .left): return String(localized: "top left")
        case (.top, .centre): return String(localized: "top centre")
        case (.top, .right): return String(localized: "top right")
        case (.top, .farRight): return String(localized: "top far right")
        case (.middle, .farLeft): return String(localized: "middle far left")
        case (.middle, .left): return String(localized: "middle left")
        case (.middle, .centre): return String(localized: "centre")
        case (.middle, .right): return String(localized: "middle right")
        case (.middle, .farRight): return String(localized: "middle far right")
        case (.bottom, .farLeft): return String(localized: "bottom far left")
        case (.bottom, .left): return String(localized: "bottom left")
        case (.bottom, .centre): return String(localized: "bottom centre")
        case (.bottom, .right): return String(localized: "bottom right")
        case (.bottom, .farRight): return String(localized: "bottom far right")
        case (_, .other(let number)): return String(localized: "row \(position.row + 1), column \(number)")
        }
    }

    private enum Row {
        case top, middle, bottom

        init(_ row: Int, of rows: Int) {
            if row == 0 { self = .top } else if row == rows - 1 { self = .bottom } else { self = .middle }
        }
    }

    private enum Column {
        case farLeft, left, centre, right, farRight
        case other(Int)

        init(_ column: Int, of columns: Int) {
            switch (columns, column) {
            case (_, 0) where columns <= 3: self = .left
            case (_, let c) where c == columns - 1 && columns <= 3: self = .right
            case (3, 1): self = .centre
            case (4, 0): self = .farLeft
            case (4, 1): self = .left
            case (4, 2): self = .right
            case (4, 3): self = .farRight
            default: self = .other(column + 1)
            }
        }
    }

    static func describe(_ occupant: Occupant) -> String {
        switch occupant {
        case .empty: String(localized: "Empty hole")
        case .mole(_, _, isHit: true): String(localized: "Whacked mole")
        case .mole(.plain, _, _): String(localized: "Mole")
        case .mole(.helmet, isCracked: true, _): String(localized: "Helmet mole, helmet cracked")
        case .mole(.helmet, isCracked: false, _): String(localized: "Helmet mole, needs two hits")
        case .mole(.golden, _, _): String(localized: "Golden mole")
        case .mole(.ice, _, _): String(localized: "Ice mole")
        case .bomb: String(localized: "Bomb, don't tap")
        case .king(let hits): String(localized: "King Mole, \(hits) hits left")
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
            case .mole: String(localized: "Mole")
            case .hatMole: String(localized: "Helmet mole")
            case .goldenMole: String(localized: "Golden mole")
            case .iceMole: String(localized: "Ice mole")
            case .bomb: String(localized: "Bomb")
            }
            return "\(what), \(place(of: position, columns: columns, rows: rows))"
        case .bossAppeared(let position, _), .bossHopped(_, let position):
            return String(localized: "King Mole, \(place(of: position, columns: columns, rows: rows))")
        case .cracked, .hit, .escaped, .bombHit, .heartLost, .perfect, .emptyTap, .comboChanged, .levelUp,
             .roundEnded, .feverStarted, .feverEnded, .bossHit, .bossDefeated, .bossEscaped:
            return nil
        }
    }
}

/// A line for VoiceOver to speak; the id makes repeats of the same text
/// still count as new.
nonisolated struct SpokenHint: Equatable, Sendable {
    let id = UUID()
    let text: String
}
