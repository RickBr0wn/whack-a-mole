import SwiftUI

nonisolated enum FitScale {
    /// The scale that shrinks `natural` to fit inside `available`. Never
    /// enlarges, and leaves anything that already fits alone.
    static func scale(natural: CGSize, available: CGSize) -> CGFloat {
        guard natural.width > 0, natural.height > 0 else { return 1 }
        return min(1, max(0, available.width) / natural.width, max(0, available.height) / natural.height)
    }
}

/// Shows content at its natural size, scaled down only when it's bigger than
/// the space it's given, keeping `margin` clear on every side. For panels
/// whose text grows with Dynamic Type on a landscape phone.
struct FitInside: ViewModifier {
    var margin: CGFloat = 0
    @State private var natural: CGSize = .zero

    func body(content: Content) -> some View {
        GeometryReader { proxy in
            let available = CGSize(width: proxy.size.width - 2 * margin, height: proxy.size.height - 2 * margin)
            content
                .fixedSize()
                .onGeometryChange(for: CGSize.self) { $0.size } action: { natural = $0 }
                .scaleEffect(FitScale.scale(natural: natural, available: available))
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}

extension View {
    func fitInside(margin: CGFloat = 0) -> some View {
        modifier(FitInside(margin: margin))
    }
}

/// Carnival text that grows with Dynamic Type when there's room, and falls
/// back to its design size, then smaller, when there isn't: long
/// translations such as "POULET EN CAOUTCHOUC" still fit their card.
struct FittingCarnivalText: View {
    let text: String
    var size: CGFloat
    var fill: Color = Theme.cream

    init(_ text: String, size: CGFloat, fill: Color = Theme.cream) {
        self.text = text
        self.size = size
        self.fill = fill
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            CarnivalText(text, size: size, fill: fill)
            CarnivalText(text, size: size, fill: fill)
                .carnivalTextCap(.large)
            CarnivalText(text, size: size * 0.82, fill: fill)
                .carnivalTextCap(.large)
            CarnivalText(text, size: size * 0.68, fill: fill)
                .carnivalTextCap(.large)
        }
    }
}

#Preview {
    VStack {
        FittingCarnivalText("CARNIVAL MALLET", size: 13)
            .frame(width: 120)
        CarnivalText("RESULTS", size: 60)
            .fitInside(margin: 10)
            .frame(width: 200, height: 60)
            .border(.red)
    }
    .padding()
    .background(Theme.wood)
}
