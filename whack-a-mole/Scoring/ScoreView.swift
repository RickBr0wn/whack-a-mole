import SwiftUI

struct ScoreView: View {
    let viewModel: ScoreViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Score: \(viewModel.points)")
                .font(.carnivalBody.monospacedDigit())

            if viewModel.multiplier > 1 {
                Text("×\(viewModel.multiplier)")
                    .font(.carnivalBody.monospacedDigit())
                    .foregroundStyle(Theme.gold)
            }

            Text("Best: \(viewModel.highScore)")
                .font(.carnivalBody.monospacedDigit())
        }
    }
}

#Preview {
    ScoreView(viewModel: .preview)
        .padding()
        .foregroundStyle(Theme.cream)
        .background(Theme.wood)
}
