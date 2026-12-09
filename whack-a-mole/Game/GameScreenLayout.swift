import CoreGraphics
import SwiftUI

/// Splits the game screen's width between the score column, the cabinet and
/// the timer column, so the three always fit side by side.
nonisolated struct GameScreenLayout: Equatable, Sendable {
    static let spacing: CGFloat = 12
    /// The narrowest a side column may get; its sign is scaled down to fit.
    static let minimumSideWidth: CGFloat = 130
    static let maximumMachineShare: CGFloat = 0.66

    let machineWidth: CGFloat
    let sideWidth: CGFloat

    /// `naturalMachineWidth` is how wide the cabinet would like to be to fit
    /// its grid at full height.
    init(screenWidth: CGFloat, naturalMachineWidth: CGFloat) {
        let width = max(0, screenWidth)
        let roomForMachine = width - 2 * (Self.minimumSideWidth + Self.spacing)
        machineWidth = max(0, min(width * Self.maximumMachineShare, roomForMachine, naturalMachineWidth))
        sideWidth = max(0, (width - machineWidth) / 2 - Self.spacing)
    }
}

/// Shows the content at its natural size, scaled down only if it's wider than
/// `width`, so a sign never pushes its neighbours off screen.
struct FitToWidth: ViewModifier {
    let width: CGFloat
    @State private var naturalWidth: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .fixedSize()
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { naturalWidth = $0 }
            .scaleEffect(naturalWidth > width && naturalWidth > 0 ? width / naturalWidth : 1)
            .frame(width: width)
    }
}

extension View {
    func fitToWidth(_ width: CGFloat) -> some View {
        modifier(FitToWidth(width: width))
    }
}
