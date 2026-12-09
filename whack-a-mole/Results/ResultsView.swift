import SwiftUI

/// The end of a round: the score counts up, stars land one at a time, and the
/// round's numbers are laid out on a big wooden sign.
struct ResultsView: View {
    @Environment(\.playSound) private var playSound

    let viewModel: ResultsViewModel
    var onPlayAgain: () -> Void = {}
    var onMenu: () -> Void = {}

    var body: some View {
        ZStack {
            CarnivalBackgroundView()
                .background(Theme.sky)
                .overlay { Theme.outline.opacity(0.55) }
                .compositingGroup()
                .ignoresSafeArea()
                .onTapGesture { viewModel.skip() }

            TimelineView(.animation) { timeline in
                let elapsed = viewModel.elapsed(at: timeline.date)
                let revealed = viewModel.timeline.revealedStars(at: elapsed)
                SignPanel(title: viewModel.title) {
                    HStack(alignment: .center, spacing: 28) {
                        scoreColumn(elapsed: elapsed, revealed: revealed)
                        statsColumn(elapsed: elapsed)
                    }
                    .padding(.top, 6)
                }
                .fixedSize()
                .overlay(alignment: .topTrailing) {
                    if viewModel.timeline.showsRibbon(at: elapsed) {
                        NewBestRibbon()
                            .fixedSize()
                            .rotationEffect(.degrees(14))
                            .frame(width: 0, alignment: .leading)
                            .offset(x: -112, y: 8)
                            .transition(.scale(scale: 2.2).combined(with: .opacity))
                    }
                }
                .animation(.spring(response: 0.32, dampingFraction: 0.55), value: viewModel.timeline.showsRibbon(at: elapsed))
                .padding(.top, 22)
                .fitInside(margin: 8)
                .sensoryFeedback(.impact(weight: .medium), trigger: revealed)
                .onChange(of: revealed) { previous, current in
                    if current > previous { playSound(.starDing, pitch: ResultsTimeline.starDingPitch(star: current)) }
                }
                .onChange(of: viewModel.coinFlight.landed(at: elapsed)) { previous, current in
                    if current > previous { playSound(.coinClink) }
                }
                .onTapGesture { viewModel.skip() }
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(0.6))
            AccessibilityNotification.Announcement(viewModel.spokenSummary).post()
        }
    }

    private func scoreColumn(elapsed: TimeInterval, revealed: Int) -> some View {
        VStack(spacing: 10) {
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(0..<3, id: \.self) { index in
                    ResultStarView(isEarned: index < revealed, size: index == 1 ? 58 : 46)
                }
            }
            CarnivalText(HUDFormatting.score(viewModel.timeline.displayedScore(at: elapsed)), size: 46)
                .monospacedDigit()
            if let target = viewModel.nextStarTarget {
                CarnivalText(String(localized: "NEXT ★ AT \(HUDFormatting.score(target))"), size: 14, fill: Theme.mustard)
            } else {
                CarnivalText(String(localized: "ALL THREE STARS!"), size: 14, fill: Theme.gold)
            }
            HStack(spacing: 12) {
                Button("Play Again", action: onPlayAgain)
                    .buttonStyle(.candy(.primary))
                Button("Menu", action: onMenu)
                    .buttonStyle(.candy(.secondary))
            }
            .padding(.top, 4)
        }
    }

    private func statsColumn(elapsed: TimeInterval) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            StatRow(label: String(localized: "ACCURACY"), value: viewModel.accuracyText)
            StatRow(label: String(localized: "BEST COMBO"), value: viewModel.bestComboText)
            StatRow(label: String(localized: "PERFECTS"), value: viewModel.perfectsText)
            CoinPayoutView(viewModel: viewModel, elapsed: elapsed)
                .padding(.top, 2)
        }
    }
}

private struct StatRow: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CarnivalText(label, size: 13, fill: Theme.mustard, outlineWidth: 1.5)
            CarnivalText(value, size: 24)
                .monospacedDigit()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label.capitalized) \(value)")
    }
}

/// A star slot that's dull until earned, then lands with a bounce.
struct ResultStarView: View {
    let isEarned: Bool
    var size: CGFloat = 46

    var body: some View {
        ZStack {
            IconView(icon: .starEmpty, size: size)
            if isEarned {
                IconView(icon: .star, size: size)
                    .shadow(color: Theme.gold, radius: 8)
                    .transition(.scale(scale: 2.4).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.28, dampingFraction: 0.5), value: isEarned)
    }
}

/// A red ribbon stamped across the corner of the sign.
struct NewBestRibbon: View {
    var body: some View {
        CarnivalText(String(localized: "NEW BEST!"), size: 20)
            .padding(.horizontal, 18)
            .padding(.vertical, 8)
            .background {
                RibbonShape()
                    .fill(Theme.tentRed)
                    .overlay { RibbonShape().stroke(Theme.outline, style: StrokeStyle(lineWidth: 3, lineJoin: .round)) }
            }
    }
}

/// A banner with swallow-tail notches cut into both ends.
struct RibbonShape: Shape {
    func path(in rect: CGRect) -> Path {
        let notch = rect.height * 0.3
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - notch, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + notch, y: rect.midY))
        path.closeSubpath()
        return path
    }
}

#Preview {
    ResultsView(viewModel: .preview)
}
