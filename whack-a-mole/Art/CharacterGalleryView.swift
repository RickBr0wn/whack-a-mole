#if DEBUG
import SwiftUI

/// Debug-only page showing every character state, standalone and sitting in a
/// hole, for screenshot checks with `DEBUG_SCREEN=characters`.
struct CharacterGalleryView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            label("Mole: idle · blink · surprised · hit · dazed")
            HStack(spacing: 18) {
                MoleCharacterView(expression: .idle, size: 130)
                MoleCharacterView(isBlinking: true, size: 130)
                MoleCharacterView(expression: .surprised, size: 130)
                MoleCharacterView(expression: .hit, size: 130)
                MoleCharacterView(expression: .dazed, size: 130)
            }
            label("In a hole (board size)")
            HStack(spacing: 28) {
                ForEach([MoleExpression.idle, .surprised, .hit], id: \.self) { expression in
                    InHolePreview(size: 110) {
                        MoleCharacterView(expression: expression, size: 110)
                    }
                }
                InHolePreview(size: 70) {
                    MoleCharacterView(size: 70)
                }
            }
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 16)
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
private struct InHolePreview<Occupant: View>: View {
    let size: CGFloat
    @ViewBuilder var occupant: Occupant

    var body: some View {
        let holeHeight = size / (261.0 / 107.0)
        let holeTop = (size - holeHeight) / 2
        ZStack(alignment: .top) {
            Image("HoleBack").resizable().aspectRatio(contentMode: .fit)
                .frame(width: size, height: holeHeight).offset(y: holeTop)
            occupant
                .frame(width: size, height: holeTop + holeHeight - 2, alignment: .top)
                .clipped()
            Image("HoleFront").resizable().aspectRatio(contentMode: .fit)
                .frame(width: size, height: holeHeight).offset(y: holeTop)
        }
        .frame(width: size, height: size, alignment: .top)
    }
}

#Preview {
    CharacterGalleryView()
}
#endif
