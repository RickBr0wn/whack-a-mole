import SwiftUI

struct GameView: View {
    let viewModel: GameViewModel
    var onExitToMenu: () -> Void = {}

    var body: some View {
        ZStack {
            GeometryReader { geometry in
                let machineHeight = geometry.size.height * 0.85
                let deckHeight = machineHeight - MachineView<EmptyView>.marqueeHeight - MachineView<EmptyView>.frameThickness - 34
                let gridWidth = BoardLayout.gridWidth(
                    forHeight: deckHeight,
                    columns: GameConstants.gridColumns,
                    rows: GameConstants.gridRows
                )
                let machineWidth = min(geometry.size.width * 0.66, gridWidth + MachineView<EmptyView>.frameThickness * 2 + 28)

                HStack(spacing: 12) {
                    SignPanel {
                        VStack(alignment: .leading, spacing: 10) {
                            HeartsView(hearts: viewModel.hearts)
                            RoundTimerView(display: viewModel.timerDisplay)
                            if viewModel.fever.isActive {
                                FeverBadgeView(fever: viewModel.fever)
                                    .transition(.scale.combined(with: .opacity))
                            }
                            ScoreView(viewModel: viewModel.scoreViewModel)
                        }
                        .foregroundStyle(Theme.cream)
                    }
                    .fixedSize()
                    .frame(maxWidth: .infinity)

                    MachineView(fever: viewModel.fever) {
                        GameBoardView(viewModel: viewModel)
                    }
                    .frame(width: machineWidth, height: machineHeight)
                    .screenShake(viewModel.effects.shake)

                    VStack {
                        Button("Menu", action: onExitToMenu)
                            .buttonStyle(.candy(.secondary))
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
            }
            .padding(.vertical, 8)
            .background { CarnivalBackgroundView() }

            if viewModel.state == .gameOver {
                Color.black.opacity(0.6)
                    .ignoresSafeArea()

                GameOverView(
                    scoreViewModel: viewModel.scoreViewModel,
                    onRestart: { viewModel.restart() },
                    onMainMenu: onExitToMenu
                )
            }
        }
    }
}

#Preview {
    GameView(viewModel: .preview)
}

#Preview("Game over") {
    GameView(viewModel: .gameOverPreview)
}
