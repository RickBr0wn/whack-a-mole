import SwiftUI

/// "+N" earned, then the wallet beneath it. Coins hop from one to the other
/// while the wallet counts up.
struct CoinPayoutView: View {
    let viewModel: ResultsViewModel
    let elapsed: TimeInterval

    private static let rowGap: CGFloat = 40
    private static let iconSize: CGFloat = 24

    var body: some View {
        let flight = viewModel.coinFlight
        let landed = flight.landed(at: elapsed)
        VStack(alignment: .leading, spacing: Self.rowGap - Self.iconSize - 16) {
            HStack(spacing: 8) {
                IconView(icon: .coin, size: Self.iconSize)
                CarnivalText(viewModel.coinsText, size: 24, fill: Theme.gold)
            }
            .frame(height: Self.iconSize + 8)
            HStack(spacing: 8) {
                IconView(icon: .coin, size: Self.iconSize)
                    .scaleEffect(landed > 0 && landed < flight.coinCount ? 1.18 : 1)
                CarnivalText(viewModel.walletText(at: elapsed), size: 20)
                    .monospacedDigit()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background {
                Capsule()
                    .fill(Theme.woodDark)
                    .overlay { Capsule().strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
            }
        }
        .overlay(alignment: .topLeading) { flyingCoins(flight) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(viewModel.coinsText) coins. Wallet \(viewModel.walletText(at: viewModel.totalDuration))")
    }

    private func flyingCoins(_ flight: CoinFlight) -> some View {
        let from = CGPoint(x: Self.iconSize / 2, y: Self.iconSize / 2 + 4)
        let to = CGPoint(x: 12 + Self.iconSize / 2, y: Self.rowGap + Self.iconSize / 2 + 2)
        return ZStack(alignment: .topLeading) {
            ForEach(0..<flight.coinCount, id: \.self) { index in
                if let progress = flight.progress(of: index, at: elapsed) {
                    let point = CoinFlight.point(progress: progress, from: from, to: to, arc: 26)
                    IconView(icon: .coin, size: Self.iconSize * 0.8)
                        .rotation3DEffect(.degrees(progress * 540), axis: (x: 0, y: 1, z: 0))
                        .position(point)
                }
            }
        }
        .frame(width: 1, height: 1, alignment: .topLeading)
        .allowsHitTesting(false)
    }
}

#Preview {
    TimelineView(.animation) { timeline in
        let viewModel = ResultsViewModel.preview
        let elapsed = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3) + viewModel.coinFlight.start - 0.3
        CoinPayoutView(viewModel: viewModel, elapsed: elapsed)
            .padding(40)
            .background(Theme.wood)
    }
}
