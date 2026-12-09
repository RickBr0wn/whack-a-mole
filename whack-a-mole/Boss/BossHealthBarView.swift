import SwiftUI

/// The King's health, shown as a banner across the cabinet's marquee.
struct BossHealthBarView: View {
    let health: Double
    let hitsRemaining: Int

    var body: some View {
        HStack(spacing: 10) {
            CrownShape()
                .fill(Theme.gold)
                .overlay { CrownShape().stroke(Theme.outline, style: StrokeStyle(lineWidth: 2, lineJoin: .round)) }
                .frame(width: 30, height: 20)
            CarnivalText(String(localized: "KING MOLE"), size: 18)
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.woodDark)
                Capsule()
                    .fill(LinearGradient(colors: [Theme.tentRed, Theme.tentRed.opacity(0.8)], startPoint: .top, endPoint: .bottom))
                    .frame(width: max(0, 150 * health))
                Capsule().strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth)
            }
            .frame(width: 150, height: 18)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: health)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background {
            Capsule()
                .fill(Theme.wood)
                .overlay { Capsule().strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
                .background { Capsule().fill(Theme.outline).offset(y: 3) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("King Mole, \(hitsRemaining) hits left")
    }
}

#Preview {
    VStack(spacing: 20) {
        BossHealthBarView(health: 1, hitsRemaining: 10)
        BossHealthBarView(health: 0.3, hitsRemaining: 3)
    }
    .padding(40)
    .background(Theme.sky)
}
