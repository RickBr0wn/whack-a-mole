import SwiftUI

struct MenuView: View {
    let viewModel: MenuViewModel
    var onStart: () -> Void = {}
    var onEndless: () -> Void = {}
    var onDaily: () -> Void = {}
    var onShop: () -> Void = {}
    var onAchievements: () -> Void = {}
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
                    HStack(spacing: 12) {
                        CoinChip(coins: viewModel.coins)
                        IconCandyButton(icon: .shop, variant: .primary, diameter: 48, action: onShop)
                        IconCandyButton(icon: .trophy, variant: .primary, diameter: 48, action: onAchievements)
                        IconCandyButton(icon: viewModel.isSoundOn ? .speakerOn : .speakerOff, variant: .secondary, diameter: 48) {
                            Task { await viewModel.toggleSound() }
                        }
                        IconCandyButton(icon: .gear, variant: .secondary, diameter: 48, action: onSettings)
                    }
                }

                VStack(spacing: 18) {
                    MenuMoleRowView(holeSize: min(geometry.size.height * 0.22, geometry.size.width * 0.1))
                    HStack(alignment: .top, spacing: 18) {
                        ModeButton(title: String(localized: "CLASSIC"), best: viewModel.bestText(for: .classic), variant: .primary, action: onStart)
                            .accessibilityHint("Ten stages of 60-second rounds")
                        ModeButton(title: String(localized: "ENDLESS"), best: viewModel.bestText(for: .endless), variant: .secondary, action: onEndless)
                            .accessibilityHint("No clock. Play until your hearts run out")
                    }
                    DailyTicketView(info: viewModel.dailyInfo, best: viewModel.bestText(for: .daily), action: onDaily)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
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

/// The coin balance on a little wooden plaque.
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

/// Today's challenge on a wooden ticket: the day's twist, your streak, and a GO button.
struct DailyTicketView: View {
    let info: DailyMenuInfo
    let best: String
    let action: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 3) {
                CarnivalText(String(localized: "DAILY CHALLENGE"), size: 14, fill: Theme.gold)
                CarnivalText(info.twist.title, size: 24)
                CarnivalText(info.twist.blurb.uppercased(), size: 12, fill: Theme.cream.opacity(0.85))
            }
            Spacer(minLength: 0)
            VStack(spacing: 6) {
                Button(action: action) {
                    Text(info.hasPlayedToday ? String(localized: "AGAIN") : String(localized: "GO"))
                }
                .buttonStyle(.candy(.danger))
                CarnivalText(info.hasPlayedToday ? "\(info.streakText) · \(best)" : info.streakText, size: 11, fill: Theme.gold)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Theme.wood)
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Theme.gold.opacity(0.7), style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                        .padding(6)
                }
                .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
                .background { RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.outline).offset(y: 5) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Daily challenge, \(info.twist.title.capitalized): \(info.twist.blurb). \(info.streakText.capitalized)")
    }
}

/// A big candy button for a game mode, with that mode's best on a plaque below.
struct ModeButton: View {
    let title: String
    let best: String
    let variant: CandyButtonVariant
    let action: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Button(action: action) {
                Text(title)
            }
            .buttonStyle(.candy(variant, size: .large))
            HStack(spacing: 6) {
                IconView(icon: .star, size: 18)
                CarnivalText(best, size: 17)
                    .monospacedDigit()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 5)
            .background {
                Capsule()
                    .fill(Theme.wood)
                    .overlay { Capsule().strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
                    .background { Capsule().fill(Theme.outline).offset(y: 3) }
            }
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title.capitalized), \(best.capitalized)")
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
