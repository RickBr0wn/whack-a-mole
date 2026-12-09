#if DEBUG
import SwiftUI

/// Debug-only: every character in a hole at board size, in colour, in
/// greyscale and blurred, for checking each can be told apart by shape alone
/// (`DEBUG_SCREEN=lineup`).
struct CharacterLineupView: View {
    private enum Filter: String, CaseIterable {
        case colour = "Colour"
        case greyscale = "Greyscale"
        case blurred = "Greyscale, blurred"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 0) {
                Color.clear.frame(width: 110, height: 1)
                ForEach(names, id: \.self) { name in
                    Text(name.uppercased())
                        .font(.carnival(12))
                        .foregroundStyle(Theme.outline)
                        .frame(width: 92)
                }
            }
            ForEach(Filter.allCases, id: \.self) { filter in
                HStack(spacing: 0) {
                    Text(filter.rawValue.uppercased())
                        .font(.carnival(12))
                        .foregroundStyle(Theme.outline)
                        .frame(width: 110, alignment: .leading)
                    lineup
                        .grayscale(filter == .colour ? 0 : 1)
                        .blur(radius: filter == .blurred ? 4 : 0)
                }
            }
        }
        .padding(.horizontal, 40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.grass.ignoresSafeArea())
    }

    private let names = ["Mole", "Helmet", "Golden", "Ice", "Bomb", "King"]

    private var lineup: some View {
        HStack(spacing: 0) {
            Group {
                OccupantInHoleView(size: 68) { MoleCharacterView(size: 68) }
                OccupantInHoleView(size: 68) { MoleCharacterView(headgear: .armyHelmet(dented: false), size: 68) }
                OccupantInHoleView(size: 68) { MoleCharacterView(headgear: .none, coat: .gold, hasSparkles: true, size: 68) }
                OccupantInHoleView(size: 68) { MoleCharacterView(headgear: .snowCap, coat: .ice, hasFrostBreath: true, size: 68) }
                OccupantInHoleView(size: 68) { BombMoleCharacterView(size: 68) }
                OccupantInHoleView(size: 68) { KingMoleCharacterView(size: 68) }
            }
            .frame(width: 92, height: 92)
        }
    }
}

#Preview {
    CharacterLineupView()
}
#endif
