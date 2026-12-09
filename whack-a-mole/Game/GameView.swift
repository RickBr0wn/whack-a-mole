import SwiftUI

struct GameView: View {
    let viewModel: GameViewModel
    var onExitToMenu: () -> Void = {}

    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            GeometryReader { geometry in
                let machineHeight = geometry.size.height * 0.85
                let deckHeight = machineHeight - MachineView<EmptyView>.marqueeHeight - MachineView<EmptyView>.frameThickness - 34
                let gridWidth = BoardLayout.gridWidth(
                    forHeight: deckHeight,
                    columns: viewModel.gridColumns,
                    rows: viewModel.gridRows
                )
                let screen = GameScreenLayout(
                    screenWidth: geometry.size.width,
                    naturalMachineWidth: gridWidth + MachineView<EmptyView>.frameThickness * 2 + 28
                )
                let machineWidth = screen.machineWidth

                HStack(alignment: .center, spacing: GameScreenLayout.spacing) {
                    SignPanel {
                        ScoreHUDView(scoreViewModel: viewModel.scoreViewModel, fever: viewModel.fever)
                    }
                    .overlay(alignment: .topTrailing) {
                        MultiplierBadgeView(multiplier: viewModel.scoreViewModel.multiplier, size: 54)
                            .rotationEffect(.degrees(12))
                            .offset(x: 16, y: -14)
                    }
                    .fitToWidth(screen.sideWidth)

                    MachineView(fever: viewModel.fever) {
                        GameBoardView(viewModel: viewModel)
                    }
                    .frame(width: machineWidth, height: machineHeight)
                    .overlay(alignment: .top) {
                        if let boss = viewModel.boss {
                            BossHealthBarView(health: boss.health, hitsRemaining: boss.hitsRemaining)
                                .offset(y: -12)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .animation(.spring(response: 0.3, dampingFraction: 0.6), value: viewModel.boss != nil)
                    .screenShake(viewModel.effects.shake)

                    VStack(alignment: .trailing, spacing: 14) {
                        IconCandyButton(icon: .pause) { viewModel.pause() }
                            .disabled(viewModel.state != .playing)
                        SignPanel {
                            RoundStatusHUDView(timer: viewModel.timerDisplay, hearts: viewModel.hearts, escapes: viewModel.escapeMeter)
                        }
                        .fitToWidth(screen.sideWidth)
                        Spacer()
                    }
                    .frame(width: screen.sideWidth, alignment: .trailing)
                }
                .carnivalTextCap(TextScale.hudCap)
                .frame(width: geometry.size.width, height: geometry.size.height)
            }
            .padding(.vertical, 8)
            .background { CarnivalBackgroundView() }
            .opacity(viewModel.results == nil ? 1 : 0)

            if let beat = viewModel.countdownBeat, !viewModel.isPaused {
                CountdownOverlayView(beat: beat, progress: viewModel.countdownProgress)
            }

            if viewModel.isPaused {
                PauseMenuView(
                    onResume: { viewModel.resume() },
                    onRestart: { viewModel.restart() },
                    onQuit: onExitToMenu
                )
                .transition(.opacity)
            }

            if let results = viewModel.results {
                ResultsView(
                    viewModel: results,
                    onPlayAgain: { viewModel.restart() },
                    onMenu: onExitToMenu
                )
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.15), value: viewModel.isPaused)
        .animation(.easeOut(duration: 0.3), value: viewModel.results == nil)
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { viewModel.pause() }
        }
    }
}

#Preview {
    GameView(viewModel: .preview)
}

#Preview("Game over") {
    GameView(viewModel: .gameOverPreview)
}
