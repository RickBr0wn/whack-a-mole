import SwiftUI

/// Something sitting in a hole: drawn between the hole's back and its front
/// rim, and clipped so the part below ground is hidden. `rise` of 1 is fully
/// up; 0 is tucked out of sight.
struct OccupantInHoleView<Occupant: View>: View {
    let size: CGFloat
    var rise: CGFloat = 1
    @ViewBuilder var occupant: Occupant

    var body: some View {
        let holeHeight = size / HoleGeometry.aspectRatio
        let holeTop = (size - holeHeight) / 2
        ZStack(alignment: .top) {
            HoleBackView()
                .frame(width: size, height: holeHeight).offset(y: holeTop)
            occupant
                .offset(y: (1 - rise) * size * 0.95)
                .frame(width: size, height: holeTop + holeHeight - 2, alignment: .top)
                .padding(.top, size * 0.35)
                .clipped()
                .offset(y: -size * 0.35)
            HoleFrontView()
                .frame(width: size, height: holeHeight).offset(y: holeTop)
        }
        .frame(width: size, height: size, alignment: .top)
    }
}

#Preview {
    HStack(spacing: 20) {
        OccupantInHoleView(size: 100) { MoleCharacterView(size: 100) }
        OccupantInHoleView(size: 100, rise: 0.5) { MoleCharacterView(expression: .surprised, size: 100) }
        OccupantInHoleView(size: 100, rise: 0) { MoleCharacterView(size: 100) }
    }
    .padding(40)
    .background(Theme.grass)
}
