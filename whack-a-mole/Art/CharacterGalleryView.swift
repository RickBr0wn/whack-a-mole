#if DEBUG
import SwiftUI

/// Debug-only page showing every character state, standalone and sitting in a
/// hole, for screenshot checks with `DEBUG_SCREEN=characters`.
struct CharacterGalleryView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            label("Mole: idle · blink · surprised · hit · dazed")
            HStack(spacing: 18) {
                MoleCharacterView(expression: .idle, size: 72)
                MoleCharacterView(isBlinking: true, size: 72)
                MoleCharacterView(expression: .surprised, size: 72)
                MoleCharacterView(expression: .hit, size: 72)
                MoleCharacterView(expression: .dazed, size: 72)
            }
            label("Helmet mole: fresh · dented · hit")
            HStack(spacing: 18) {
                MoleCharacterView(headgear: .armyHelmet(dented: false), size: 72)
                MoleCharacterView(expression: .surprised, headgear: .armyHelmet(dented: true), size: 72)
                MoleCharacterView(expression: .hit, headgear: .armyHelmet(dented: true), size: 72)
                OccupantInHoleView(size: 68) {
                    MoleCharacterView(expression: .surprised, headgear: .armyHelmet(dented: true), size: 68)
                }
            }
            label("Golden mole: sparkling · surprised · hit · in hole")
            HStack(spacing: 18) {
                MoleCharacterView(headgear: .none, coat: .gold, hasSparkles: true, size: 72)
                MoleCharacterView(expression: .surprised, headgear: .none, coat: .gold, hasSparkles: true, size: 72)
                MoleCharacterView(expression: .hit, headgear: .none, coat: .gold, size: 72)
                OccupantInHoleView(size: 68) {
                    MoleCharacterView(headgear: .none, coat: .gold, hasSparkles: true, size: 68)
                }
            }
            label("Ice mole: frosty · surprised · hit · in hole")
            HStack(spacing: 18) {
                MoleCharacterView(headgear: .snowCap, coat: .ice, hasFrostBreath: true, size: 72)
                MoleCharacterView(expression: .surprised, headgear: .snowCap, coat: .ice, hasFrostBreath: true, size: 72)
                MoleCharacterView(expression: .hit, headgear: .snowCap, coat: .ice, size: 72)
                OccupantInHoleView(size: 68) {
                    MoleCharacterView(headgear: .snowCap, coat: .ice, hasFrostBreath: true, size: 68)
                }
            }
            label("Bomb mole: lit · blink off · exploded · blurred vs mole")
            HStack(spacing: 18) {
                BombMoleCharacterView(size: 72)
                BombMoleCharacterView(eyesGlowing: false, sparkScale: 0.75, size: 72)
                BombMoleCharacterView(expression: .exploded, size: 72)
                OccupantInHoleView(size: 68) { BombMoleCharacterView(size: 68) }
                    .blur(radius: 5)
                OccupantInHoleView(size: 68) { MoleCharacterView(size: 68) }
                    .blur(radius: 5)
                OccupantInHoleView(size: 68) { MoleCharacterView(headgear: .armyHelmet(dented: false), size: 68) }
                    .blur(radius: 5)
            }
            label("In a hole (board size)")
            HStack(spacing: 28) {
                ForEach([MoleExpression.idle, .surprised, .hit], id: \.self) { expression in
                    OccupantInHoleView(size: 68) {
                        MoleCharacterView(expression: expression, size: 68)
                    }
                }
                OccupantInHoleView(size: 70) {
                    MoleCharacterView(size: 70)
                }
                OccupantInHoleView(size: 68) {
                    BombMoleCharacterView(size: 68)
                }
                OccupantInHoleView(size: 68) {
                    BombMoleCharacterView(expression: .exploded, size: 68)
                }
            }
        }
        .padding(.horizontal, 28)
        .padding(.top, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Theme.sky.ignoresSafeArea())
    }

    private func label(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.carnivalCaption)
            .foregroundStyle(Theme.outline)
    }
}

/// Mirrors the board cell's layering (hole back, clipped occupant, hole front).
#Preview {
    CharacterGalleryView()
}
#endif
