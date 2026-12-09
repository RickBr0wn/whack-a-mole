import SwiftUI

nonisolated enum SignPanelLayout {
    static let preferredPlankHeight: CGFloat = 34
    static let nailInset: CGFloat = 14

    /// Y positions of the seams between planks, spread evenly so every plank
    /// is as close as possible to the preferred height.
    static func plankSeams(height: CGFloat, preferredPlankHeight: CGFloat = preferredPlankHeight) -> [CGFloat] {
        guard height > 0, preferredPlankHeight > 0 else { return [] }
        let plankCount = max(1, Int((height / preferredPlankHeight).rounded()))
        let plankHeight = height / CGFloat(plankCount)
        return (1..<plankCount).map { CGFloat($0) * plankHeight }
    }

    static func nailCentres(in size: CGSize, inset: CGFloat = nailInset) -> [CGPoint] {
        guard size.width > inset * 2, size.height > inset * 2 else { return [] }
        return [
            CGPoint(x: inset, y: inset),
            CGPoint(x: size.width - inset, y: inset),
            CGPoint(x: inset, y: size.height - inset),
            CGPoint(x: size.width - inset, y: size.height - inset),
        ]
    }
}

struct SignPanel<Content: View>: View {
    var title: String?
    @ViewBuilder var content: Content

    private static var cornerRadius: CGFloat { 22 }
    private static var shadowDepth: CGFloat { 6 }
    private static var bannerRise: CGFloat { 26 }

    var body: some View {
        content
            .padding(.horizontal, 32)
            .padding(.top, title == nil ? 28 : 34)
            .padding(.bottom, 28)
            .background { boards }
            .overlay(alignment: .top) {
                if let title {
                    banner(title)
                        .offset(y: -Self.bannerRise)
                }
            }
            .padding(.top, title == nil ? 0 : Self.bannerRise)
            .padding(.bottom, Self.shadowDepth)
    }

    private var boards: some View {
        let shape = RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
        return shape
            .fill(Theme.wood)
            .overlay {
                Canvas { context, size in
                    for seam in SignPanelLayout.plankSeams(height: size.height) {
                        var line = Path()
                        line.move(to: CGPoint(x: 0, y: seam))
                        line.addLine(to: CGPoint(x: size.width, y: seam))
                        context.stroke(line, with: .color(Theme.woodDark), lineWidth: 2.5)
                    }
                    for centre in SignPanelLayout.nailCentres(in: size) {
                        let head = Path(ellipseIn: CGRect(x: centre.x - 4, y: centre.y - 4, width: 8, height: 8))
                        context.fill(head, with: .color(Theme.woodDark))
                        let shine = Path(ellipseIn: CGRect(x: centre.x - 2, y: centre.y - 2.5, width: 3, height: 3))
                        context.fill(shine, with: .color(Theme.cream.opacity(0.6)))
                    }
                }
                .clipShape(shape)
            }
            .overlay(alignment: .top) {
                shape
                    .fill(.white.opacity(0.12))
                    .frame(height: 10)
                    .padding(.horizontal, 12)
                    .padding(.top, 4)
            }
            .overlay { shape.strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
            .background {
                shape
                    .fill(Theme.outline)
                    .offset(y: Self.shadowDepth)
            }
    }

    private func banner(_ title: String) -> some View {
        CarnivalText(title, size: 28)
            .padding(.horizontal, 22)
            .padding(.vertical, 2)
            .background {
                Capsule()
                    .fill(Theme.tentRed)
                    .overlay { Capsule().strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
            }
    }
}

#Preview("Dialog") {
    SignPanel(title: "PAUSED") {
        VStack(spacing: 14) {
            Button("Resume") {}.buttonStyle(.candy(.primary, size: .large))
            Button("Restart") {}.buttonStyle(.candy(.secondary))
            Button("Quit") {}.buttonStyle(.candy(.danger))
        }
    }
    .padding(40)
    .background(Theme.sky)
}

#Preview("No title") {
    SignPanel {
        CarnivalText("Best 4,100", size: 28)
    }
    .padding(40)
    .background(Theme.grass)
}
