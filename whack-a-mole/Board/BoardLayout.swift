import CoreGraphics

/// Sizes the hole grid to fill the space it's given. A cell is exactly as tall
/// as what it shows (a mole standing in a hole), so no height is wasted, and
/// the hole width is set by whichever of the width or height runs out first.
nonisolated struct BoardLayout: Equatable, Sendable {
    /// Cell height as a fraction of cell width: the mole occupies the top half
    /// and the hole sits centred on that line, ending half a hole lower.
    static let cellHeightRatio: CGFloat = 0.5 + 0.5 / HoleGeometry.aspectRatio
    static let horizontalGapRatio: CGFloat = 0.22
    static let verticalGapRatio: CGFloat = 0.08

    let cellWidth: CGFloat
    let columns: Int
    let rows: Int

    var cellHeight: CGFloat { cellWidth * Self.cellHeightRatio }
    var horizontalSpacing: CGFloat { cellWidth * Self.horizontalGapRatio }
    var verticalSpacing: CGFloat { cellWidth * Self.verticalGapRatio }

    var gridSize: CGSize {
        CGSize(
            width: cellWidth * CGFloat(columns) + horizontalSpacing * CGFloat(max(columns - 1, 0)),
            height: cellHeight * CGFloat(rows) + verticalSpacing * CGFloat(max(rows - 1, 0))
        )
    }

    init(fitting available: CGSize, columns: Int, rows: Int) {
        self.columns = max(columns, 1)
        self.rows = max(rows, 1)
        let widthUnits = CGFloat(self.columns) + Self.horizontalGapRatio * CGFloat(self.columns - 1)
        let heightUnits = Self.cellHeightRatio * CGFloat(self.rows) + Self.verticalGapRatio * CGFloat(self.rows - 1)
        let byWidth = max(0, available.width) / widthUnits
        let byHeight = max(0, available.height) / heightUnits
        cellWidth = min(byWidth, byHeight)
    }

    /// Top-left corner of a cell when the grid is centred in `container`.
    func cellOrigin(column: Int, row: Int, in container: CGSize) -> CGPoint {
        let grid = gridSize
        return CGPoint(
            x: (container.width - grid.width) / 2 + CGFloat(column) * (cellWidth + horizontalSpacing),
            y: (container.height - grid.height) / 2 + CGFloat(row) * (cellHeight + verticalSpacing)
        )
    }

    /// Where a strike lands: the finger's point if there was one, otherwise
    /// the centre of the hole.
    func strikePoint(column: Int, row: Int, touch: CGPoint?, in container: CGSize) -> CGPoint {
        let origin = cellOrigin(column: column, row: row, in: container)
        let unit = touch ?? CGPoint(x: 0.5, y: 0.5 / Self.cellHeightRatio)
        return CGPoint(x: origin.x + unit.x * cellWidth, y: origin.y + unit.y * cellHeight)
    }

    /// Width of the grid whose height exactly fills `height`.
    static func gridWidth(forHeight height: CGFloat, columns: Int, rows: Int) -> CGFloat {
        BoardLayout(fitting: CGSize(width: .greatestFiniteMagnitude, height: height), columns: columns, rows: rows)
            .gridSize.width
    }
}

/// Positions of the carnival light bulbs along the top of the machine.
nonisolated enum MarqueeLayout {
    static func bulbCentres(width: CGFloat, inset: CGFloat, preferredSpacing: CGFloat) -> [CGFloat] {
        let span = width - inset * 2
        guard span > 0, preferredSpacing > 0 else { return [] }
        let gaps = max(1, Int((span / preferredSpacing).rounded()))
        let spacing = span / CGFloat(gaps)
        return (0...gaps).map { inset + CGFloat($0) * spacing }
    }
}
