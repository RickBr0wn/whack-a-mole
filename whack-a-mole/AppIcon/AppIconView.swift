import SwiftUI

/// The three looks iOS asks an app icon for.
nonisolated enum AppIconVariant: String, CaseIterable, Sendable {
    case light
    case dark
    case tinted

    /// The file each is exported to, as named in the asset catalog.
    var fileName: String { "AppIcon-\(rawValue).png" }
}

/// The app icon, drawn with the game's own characters: the hard-hat mole
/// bursting out of a hole under a swinging mallet, on a carnival sunburst.
/// Big shapes only, so it still reads at 60 points on a home screen.
struct AppIconView: View {
    var variant: AppIconVariant = .light
    var size: CGFloat = 1024

    var body: some View {
        ZStack {
            background
            RaysShape(count: 14)
                .fill(rayColour)
                .scaleEffect(1.6)
                .offset(y: size * 0.12)
            OccupantInHoleView(size: size * 0.8) {
                MoleCharacterView(expression: .surprised, size: size * 0.8)
            }
            .offset(y: size * 0.2)
            Ellipse()
                .fill(variant == .light ? Theme.grass : Theme.grassDark)
                .overlay { Ellipse().stroke(Theme.outline, lineWidth: size * 0.012) }
                .frame(width: size * 1.6, height: size * 0.5)
                .offset(y: size * 0.56)
            HammerView(style: .wooden, angle: -34, size: size * 0.5)
                .offset(x: size * 0.36, y: -size * 0.43)
        }
        .frame(width: size, height: size)
        .clipped()
        .grayscale(variant == .tinted ? 1 : 0)
        .brightness(variant == .tinted ? 0.08 : 0)
    }

    @ViewBuilder
    private var background: some View {
        switch variant {
        case .light:
            RadialGradient(colors: [Theme.sky, Theme.skyDeep], center: .init(x: 0.5, y: 0.62), startRadius: 0, endRadius: size * 0.75)
        case .dark, .tinted:
            RadialGradient(colors: [Theme.woodDark, Color.black], center: .init(x: 0.5, y: 0.62), startRadius: 0, endRadius: size * 0.75)
        }
    }

    private var rayColour: Color {
        switch variant {
        case .light: Theme.cream.opacity(0.28)
        case .dark, .tinted: Theme.mustard.opacity(0.14)
        }
    }
}

/// Wedge-shaped rays fanning out from the centre, every other gap left empty.
struct RaysShape: Shape {
    let count: Int

    func path(in rect: CGRect) -> Path {
        let centre = CGPoint(x: rect.midX, y: rect.midY)
        let radius = hypot(rect.width, rect.height)
        let step = 2 * Double.pi / Double(max(count, 1) * 2)
        var path = Path()
        for index in 0..<count {
            let start = Double(index) * 2 * step
            path.move(to: centre)
            path.addLine(to: CGPoint(x: centre.x + cos(start) * radius, y: centre.y + sin(start) * radius))
            path.addLine(to: CGPoint(x: centre.x + cos(start + step) * radius, y: centre.y + sin(start + step) * radius))
            path.closeSubpath()
        }
        return path
    }
}

#Preview {
    HStack(spacing: 20) {
        ForEach(AppIconVariant.allCases, id: \.self) { variant in
            AppIconView(variant: variant, size: 200)
                .clipShape(RoundedRectangle(cornerRadius: 44, style: .continuous))
        }
    }
    .padding()
}
