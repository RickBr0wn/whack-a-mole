import CoreGraphics

/// Where the mole riding the loading bar sits: at the tip of the fill, but
/// never so close to either end that it hangs off the track.
nonisolated enum LoadingBarLayout {
    static func moleCentreX(progress: Double, trackWidth: CGFloat, moleWidth: CGFloat) -> CGFloat {
        let clamped = CGFloat(min(1, max(0, progress)))
        let half = moleWidth / 2
        return min(trackWidth - half, max(half, trackWidth * clamped))
    }
}
