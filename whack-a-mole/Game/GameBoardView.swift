import SwiftUI

struct GameBoardView: View {
    let viewModel: GameViewModel

    private static let holeAspectRatio: CGFloat = HoleGeometry.aspectRatio
    private static let clipInset: CGFloat = 2

    var body: some View {
        GeometryReader { geometry in
            let layout = BoardLayout(
                fitting: geometry.size,
                columns: GameConstants.gridColumns,
                rows: GameConstants.gridRows
            )
            VStack(spacing: layout.verticalSpacing) {
                ForEach(0..<GameConstants.gridRows, id: \.self) { row in
                    HStack(spacing: layout.horizontalSpacing) {
                        ForEach(0..<GameConstants.gridColumns, id: \.self) { column in
                            cell(at: GridPosition(column: column, row: row), size: layout.cellWidth)
                                .frame(height: layout.cellHeight, alignment: .top)
                        }
                    }
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .overlay {
                EffectsLayer(log: viewModel.effectLog, layout: layout, container: geometry.size)
            }
            .overlay {
                HammerLayer(strike: viewModel.lastStrike, layout: layout, container: geometry.size)
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: viewModel.lastStrike?.id)
    }

    @ViewBuilder
    private func cell(at position: GridPosition, size: CGFloat) -> some View {
        let holeHeight = size / Self.holeAspectRatio
        let holeTop = (size - holeHeight) / 2
        let visibleHeight = holeTop + holeHeight - Self.clipInset
        let mole = viewModel.moles.first(where: { $0.position == position })
        let bomb = viewModel.bombs.first(where: { $0.position == position })
        let scorePopEvent = viewModel.lastScorePop.flatMap { $0.position == position ? $0 : nil }

        ZStack(alignment: .top) {
            HoleBackView()
                .frame(width: size, height: holeHeight)
                .offset(y: holeTop)

            HoleOccupantView(
                mole: mole,
                bomb: bomb,
                size: size,
                visibleHeight: visibleHeight,
                moleViewModel: viewModel.moleViewModel(for:),
                bombViewModel: viewModel.bombViewModel(for:)
            )

            HoleFrontView()
                .frame(width: size, height: holeHeight)
                .offset(y: holeTop)

            DirtPuffView(trigger: mole?.id ?? bomb?.id)
                .frame(width: size * 0.8, height: holeHeight)
                .offset(y: holeTop - holeHeight * 0.35)

            ScorePopView(event: scorePopEvent)
                .frame(width: size, alignment: .top)
                .offset(y: holeTop)
        }
        .frame(width: size, height: size * BoardLayout.cellHeightRatio, alignment: .top)
        .contentShape(Rectangle())
        .onTapDown { location in
            let cellHeight = size * BoardLayout.cellHeightRatio
            let touch = CGPoint(x: location.x / size, y: location.y / max(cellHeight, 1))
            viewModel.handleTap(at: position, touch: touch)
        }
    }
}

/// Owns the pop-up/pop-down animation for a single hole. The clip window stays
/// permanently present so it always masks content correctly; only the mole's
/// offset inside it is animated. A retreating mole is retained briefly in
/// `displayedMole` after `GameViewModel` removes it from the model, so there's
/// something left to animate sliding back down.
private struct HoleOccupantView: View {
    let mole: MoleModel?
    let bomb: BombModel?
    let size: CGFloat
    let visibleHeight: CGFloat
    let moleViewModel: (MoleModel) -> MoleViewModel
    let bombViewModel: (BombModel) -> BombViewModel

    @State private var displayedMole: MoleModel?
    @State private var isMoleRisen: Bool

    private static let popDuration: TimeInterval = 0.3

    /// Room above the cell so hats, fuses and the pop-up stretch aren't
    /// clipped; the window only needs to mask the bottom, at the hole's lip.
    private var headroom: CGFloat { size * 0.35 }

    init(
        mole: MoleModel?,
        bomb: BombModel?,
        size: CGFloat,
        visibleHeight: CGFloat,
        moleViewModel: @escaping (MoleModel) -> MoleViewModel,
        bombViewModel: @escaping (BombModel) -> BombViewModel
    ) {
        self.mole = mole
        self.bomb = bomb
        self.size = size
        self.visibleHeight = visibleHeight
        self.moleViewModel = moleViewModel
        self.bombViewModel = bombViewModel
        _displayedMole = State(initialValue: mole)
        _isMoleRisen = State(initialValue: mole != nil)
    }

    var body: some View {
        ZStack(alignment: .top) {
            if let displayedMole {
                MoleView(viewModel: moleViewModel(displayedMole))
                    .id(displayedMole.id)
                    .offset(y: isMoleRisen ? 0 : visibleHeight)
            }
            if let bomb {
                BombView(viewModel: bombViewModel(bomb))
                    .modifier(TelegraphedRise(distance: visibleHeight, duration: GameConstants.bombRiseDuration))
                    .id(bomb.id)
            }
        }
        .frame(width: size, height: visibleHeight, alignment: .top)
        .padding(.top, headroom)
        .clipped()
        .offset(y: -headroom)
        .onChange(of: mole) { _, newMole in
            syncMole(newMole)
        }
    }

    private func syncMole(_ newMole: MoleModel?) {
        guard newMole?.id != displayedMole?.id else {
            displayedMole = newMole
            return
        }

        if let newMole {
            displayedMole = newMole
            isMoleRisen = false
            withAnimation(.spring(response: Self.popDuration, dampingFraction: 0.62)) {
                isMoleRisen = true
            }
        } else {
            withAnimation(.easeOut(duration: Self.popDuration)) {
                isMoleRisen = false
            }
            let staleMoleID = displayedMole?.id
            Task {
                try? await Task.sleep(for: .seconds(Self.popDuration))
                if displayedMole?.id == staleMoleID {
                    displayedMole = nil
                }
            }
        }
    }
}

/// Draws a hammer swing for each recent strike, at the finger's point (or the
/// hole's centre for taps without one).
private struct HammerLayer: View {
    let strike: HammerStrike?
    let layout: BoardLayout
    let container: CGSize

    @State private var queue = HammerStrikeQueue()

    var body: some View {
        let hammerSize = layout.cellWidth * 0.9
        ZStack {
            ForEach(queue.strikes) { strike in
                let point = layout.strikePoint(
                    column: strike.position.column,
                    row: strike.position.row,
                    touch: strike.touch,
                    in: container
                )
                HammerSwingView(size: hammerSize)
                    .position(
                        x: point.x + (0.5 - HammerView.impactPoint.x) * hammerSize,
                        y: point.y + (0.5 - HammerView.impactPoint.y) * hammerSize
                    )
            }
        }
        .frame(width: container.width, height: container.height)
        .allowsHitTesting(false)
        .onChange(of: strike) { _, newStrike in
            if let newStrike { queue.add(newStrike) }
        }
    }
}

/// Slides an occupant up from below the hole over `duration`. Used for the
/// bomb, whose rise matches the engine's window in which it can't be detonated.
private struct TelegraphedRise: ViewModifier {
    let distance: CGFloat
    let duration: TimeInterval

    @State private var isRisen = false

    func body(content: Content) -> some View {
        content
            .offset(y: isRisen ? 0 : distance)
            .onAppear {
                withAnimation(.easeOut(duration: duration)) {
                    isRisen = true
                }
            }
    }
}

/// Floats "+N" up from a hole and fades it out when a `ScorePopEvent` arrives
/// for that position. Retains the event briefly in local state after it's
/// consumed, the same "hold, animate, then self-clear" pattern used by
/// `HoleOccupantView` for the mole retreat animation.
private struct ScorePopView: View {
    let event: ScorePopEvent?

    @State private var displayedEvent: ScorePopEvent?
    @State private var riseOffset: CGFloat = 0
    @State private var opacity: Double = 0

    private static let duration: TimeInterval = 0.6
    private static let riseDistance: CGFloat = 40

    var body: some View {
        Group {
            if let displayedEvent {
                Text("+\(displayedEvent.points)")
                    .font(.headline.bold())
                    .foregroundStyle(.yellow)
                    .offset(y: riseOffset)
                    .opacity(opacity)
            }
        }
        .onChange(of: event) { _, newEvent in
            guard let newEvent else { return }
            displayedEvent = newEvent
            riseOffset = 0
            opacity = 1
            withAnimation(.easeOut(duration: Self.duration)) {
                riseOffset = -Self.riseDistance
                opacity = 0
            }
            let eventID = newEvent.id
            Task {
                try? await Task.sleep(for: .seconds(Self.duration))
                if displayedEvent?.id == eventID {
                    displayedEvent = nil
                }
            }
        }
    }
}

#Preview {
    GameBoardView(viewModel: .preview)
}
