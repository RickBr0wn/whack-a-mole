import SwiftUI

struct LoadingView: View {
    let viewModel: LoadingViewModel

    var body: some View {
        GeometryReader { geometry in
            let signWidth = min(geometry.size.width * 0.42, geometry.size.height * 0.9)
            VStack(spacing: 34) {
                TitleSignView(width: signWidth)
                LoadingBarView(progress: viewModel.progress, width: signWidth * 1.05)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .background { CarnivalBackgroundView().ignoresSafeArea() }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Loading")
        .accessibilityValue("\(Int(viewModel.progress * 100)) percent")
    }
}

/// A wooden track that fills with grass, with a mole popping out of a hole at
/// the leading edge and riding it along.
struct LoadingBarView: View {
    let progress: Double
    var width: CGFloat = 340

    private var height: CGFloat { width * 0.085 }
    private var moleSize: CGFloat { width * 0.26 }

    var body: some View {
        let track = Capsule()
        let fillWidth = max(height, width * CGFloat(min(1, max(0, progress))))
        ZStack(alignment: .leading) {
            track.fill(Theme.woodDark)
            track
                .fill(LinearGradient(colors: [Theme.grass, Theme.grassDark], startPoint: .top, endPoint: .bottom))
                .frame(width: fillWidth)
            track.strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth)
        }
        .frame(width: width, height: height)
        .background { track.fill(Theme.outline).offset(y: 4) }
        .overlay(alignment: .bottomLeading) {
            TimelineView(.animation) { timeline in
                let bob = sin(timeline.date.timeIntervalSinceReferenceDate * 9) * 0.04
                OccupantInHoleView(size: moleSize, rise: 0.96 + bob) {
                    MoleCharacterView(expression: .idle, size: moleSize)
                }
            }
            .frame(width: moleSize, height: moleSize)
            .offset(
                x: LoadingBarLayout.moleCentreX(progress: progress, trackWidth: width, moleWidth: moleSize) - moleSize / 2,
                y: moleSize * 0.3
            )
            .animation(.linear(duration: 0.05), value: progress)
        }
        .padding(.top, moleSize * 0.6)
    }
}

#Preview {
    LoadingView(viewModel: .preview)
}
