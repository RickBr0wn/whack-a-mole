import SwiftUI

nonisolated enum CarnivalIcon: String, CaseIterable, Sendable {
    case heart
    case heartEmpty
    case coin
    case star
    case starEmpty
    case pause
    case speakerOn
    case speakerOff
    case music
    case gear
    case padlock
    case back
    case shop
    case trophy

    var accessibilityLabel: String {
        switch self {
        case .heart: String(localized: "Heart")
        case .heartEmpty: String(localized: "Lost heart")
        case .coin: String(localized: "Coin")
        case .star: String(localized: "Star")
        case .starEmpty: String(localized: "Empty star")
        case .pause: String(localized: "Pause")
        case .speakerOn: String(localized: "Sound on")
        case .speakerOff: String(localized: "Sound off")
        case .music: String(localized: "Music")
        case .gear: String(localized: "Settings")
        case .padlock: String(localized: "Locked")
        case .back: String(localized: "Back")
        case .shop: String(localized: "Shop")
        case .trophy: String(localized: "Achievements")
        }
    }
}

struct IconView: View {
    let icon: CarnivalIcon
    var size: CGFloat = 32

    private var lineWidth: CGFloat { max(1.5, size * 0.07) }

    var body: some View {
        glyph
            .frame(width: size, height: size)
            .accessibilityElement()
            .accessibilityLabel(icon.accessibilityLabel)
    }

    @ViewBuilder
    private var glyph: some View {
        switch icon {
        case .heart:
            outlined(HeartShape(), fill: Theme.tentRed)
                .overlay(alignment: .topLeading) { shine.offset(x: size * 0.2, y: size * 0.2) }
        case .heartEmpty:
            outlined(HeartShape(), fill: Theme.woodDark.opacity(0.5))
        case .coin:
            ZStack {
                outlined(Circle(), fill: Theme.gold)
                Circle()
                    .strokeBorder(Theme.mustard, lineWidth: lineWidth * 1.2)
                    .padding(size * 0.16)
                Capsule()
                    .fill(Theme.mustard)
                    .frame(width: size * 0.14, height: size * 0.42)
            }
        case .star:
            outlined(StarShape(), fill: Theme.gold)
        case .starEmpty:
            outlined(StarShape(), fill: Theme.woodDark.opacity(0.5))
        case .pause:
            outlined(PauseShape(), fill: Theme.cream)
        case .speakerOn:
            outlined(SpeakerShape(), fill: Theme.cream)
                .overlay {
                    outlined(SoundWavesShape(), fill: Theme.cream)
                        .offset(x: size * 0.12)
                }
        case .speakerOff:
            outlined(SpeakerShape(), fill: Theme.cream)
                .overlay {
                    outlined(CrossShape(), fill: Theme.tentRed)
                        .frame(width: size * 0.26, height: size * 0.26)
                        .offset(x: size * 0.3)
                }
        case .music:
            outlined(MusicNoteShape(), fill: Theme.cream)
        case .gear:
            outlined(GearShape(), fill: Theme.cream, eoFill: true)
        case .padlock:
            ZStack {
                PadlockShackleShape()
                    .stroke(Theme.outline, style: StrokeStyle(lineWidth: size * 0.2, lineCap: .round))
                PadlockShackleShape()
                    .stroke(Theme.cream.opacity(0.85), style: StrokeStyle(lineWidth: size * 0.08, lineCap: .round))
                outlined(PadlockBodyShape(), fill: Theme.gold)
                Capsule()
                    .fill(Theme.outline)
                    .frame(width: size * 0.09, height: size * 0.2)
                    .offset(y: size * 0.2)
            }
        case .back:
            outlined(BackArrowShape(), fill: Theme.cream)
        case .trophy:
            ZStack {
                outlined(TrophyHandlesShape(), fill: .clear)
                outlined(TrophyCupShape(), fill: Theme.gold)
                Capsule()
                    .fill(.white.opacity(0.5))
                    .frame(width: size * 0.07, height: size * 0.24)
                    .offset(x: -size * 0.1, y: -size * 0.12)
            }
        case .shop:
            ZStack {
                PadlockShackleShape()
                    .stroke(Theme.outline, style: StrokeStyle(lineWidth: size * 0.16, lineCap: .round))
                PadlockShackleShape()
                    .stroke(Theme.cream, style: StrokeStyle(lineWidth: size * 0.06, lineCap: .round))
                outlined(ShoppingBagShape(), fill: Theme.tentRed)
                StarShape()
                    .fill(Theme.gold)
                    .frame(width: size * 0.3, height: size * 0.3)
                    .offset(y: size * 0.17)
            }
        }
    }

    private var shine: some View {
        Ellipse()
            .fill(.white.opacity(0.55))
            .frame(width: size * 0.16, height: size * 0.11)
            .rotationEffect(.degrees(-30))
    }

    private func outlined(_ shape: some Shape, fill: Color, eoFill: Bool = false) -> some View {
        shape
            .fill(fill, style: FillStyle(eoFill: eoFill))
            .overlay {
                shape.stroke(Theme.outline, style: StrokeStyle(lineWidth: lineWidth, lineJoin: .round))
            }
    }
}

#Preview("Icons") {
    HStack(spacing: 16) {
        ForEach(CarnivalIcon.allCases, id: \.self) { icon in
            IconView(icon: icon, size: 44)
        }
    }
    .padding(24)
    .background(Theme.sky)
}
