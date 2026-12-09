import SwiftUI

struct GameView: View {
    let viewModel: GameViewModel
    var onExitToMenu: () -> Void = {}

    var body: some View {
        ZStack {
            VStack(spacing: 16) {
                HStack {
                    Text(String(format: "Time: %.1fs", viewModel.elapsedTime))
                        .font(.title3.monospacedDigit())
                    Spacer()
                    Button("Menu", action: onExitToMenu)
                    .buttonStyle(.bordered)
                }
                .padding(.horizontal)

                ScoreView(viewModel: viewModel.scoreViewModel)

                GameBoardView(viewModel: viewModel)
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.ground.ignoresSafeArea())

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
