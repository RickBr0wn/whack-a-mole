import SwiftUI

struct MenuView: View {
    let viewModel: MenuViewModel
    var onStart: () -> Void = {}
    var onSettings: () -> Void = {}

    var body: some View {
        GeometryReader { geometry in
            let signWidth = min(geometry.size.width * 0.4, geometry.size.height * 0.85)
            HStack(alignment: .center, spacing: geometry.size.width * 0.05) {
                VStack(spacing: 22) {
                    TitleSignView(width: signWidth)
                        .background(alignment: .topTrailing) {
                            RestingHammerView(size: signWidth * 0.5)
                                .offset(x: signWidth * 0.2, y: -signWidth * 0.06)
                        }
                    Button(action: onStart) {
                        Text("PLAY")
                            .frame(minWidth: signWidth * 0.45)
                    }
                    .buttonStyle(.candy(.primary, size: .large))
                    .accessibilityHint("Starts a 60-second round")
                }

                VStack(spacing: 18) {
                    MenuMoleRowView(holeSize: min(geometry.size.height * 0.3, geometry.size.width * 0.13))
                    HStack(spacing: 12) {
                        BestScoreChip(highScore: viewModel.highScore)
                        CoinChip(coins: viewModel.coins)
                    }
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .overlay(alignment: .topTrailing) {
                HStack(spacing: 12) {
                    IconCandyButton(icon: viewModel.isSoundOn ? .speakerOn : .speakerOff, variant: .secondary, diameter: 48) {
                        Task { await viewModel.toggleSound() }
                    }
                    IconCandyButton(icon: .gear, variant: .secondary, diameter: 48, action: onSettings)
                }
                .padding(.top, 4)
            }
        }
        .padding(.vertical, 12)
        .background { CarnivalBackgroundView().ignoresSafeArea() }
        .task { await viewModel.playMenuMusic() }
    }
}

/// Three holes on a patch of grass with moles taking turns to peek out.
struct MenuMoleRowView: View {
    let holeSize: CGFloat

    var body: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            HStack(spacing: holeSize * 0.18) {
                ForEach(0..<MenuMoleShow.holeCount, id: \.self) { hole in
                    let variant = MenuMoleShow.variant(hole: hole, at: time)
                    OccupantInHoleView(size: holeSize, rise: MenuMoleShow.rise(hole: hole, at: time)) {
                        MoleCharacterView(
                            expression: MenuMoleShow.isSurprised(hole: hole, at: time) ? .surprised : .idle,
                            headgear: MoleViewModel.headgear(for: variant),
                            coat: variant.coat,
                            size: holeSize
                        )
                    }
                }
            }
            .padding(.horizontal, holeSize * 0.25)
            .padding(.top, holeSize * 0.15)
            .padding(.bottom, holeSize * 0.05)
            .background {
                Capsule()
                    .fill(Theme.grass)
                    .overlay { Capsule().strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
                    .background { Capsule().fill(Theme.outline).offset(y: 6) }
                    .padding(.top, holeSize * 0.3)
            }
        }
        .accessibilityHidden(true)
    }
}

/// "★ BEST 24,650" on a little wooden plaque.
struct CoinChip: View {
    let coins: Int

    var body: some View {
        HStack(spacing: 8) {
            IconView(icon: .coin, size: 24)
            CarnivalText(HUDFormatting.score(coins), size: 22, fill: Theme.gold)
                .monospacedDigit()
                .contentTransition(.numericText(value: Double(coins)))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
        .background {
            Capsule()
                .fill(Theme.wood)
                .overlay { Capsule().strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
                .background { Capsule().fill(Theme.outline).offset(y: 4) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(coins) coins")
    }
}

struct BestScoreChip: View {
    let highScore: Int

    var body: some View {
        HStack(spacing: 8) {
            IconView(icon: .star, size: 24)
            CarnivalText("BEST \(HUDFormatting.score(highScore))", size: 22)
                .monospacedDigit()
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
        .background {
            Capsule()
                .fill(Theme.wood)
                .overlay { Capsule().strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
                .background { Capsule().fill(Theme.outline).offset(y: 4) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Best score \(highScore)")
    }
}

/// The mallet propped behind the title sign, rocking gently as if someone
/// just leaned it there.
struct RestingHammerView: View {
    let size: CGFloat

    var body: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            HammerView(angle: 38 + 3 * sin(time * 1.6), size: size)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

#Preview {
    MenuView(viewModel: .preview)
}
