import Foundation

/// What the screen needs to know about Fever: whether it's on, and how much is left.
nonisolated struct FeverDisplay: Equatable, Sendable {
    let remaining: TimeInterval
    let duration: TimeInterval

    var isActive: Bool { remaining > 0 }

    /// 1 when Fever has just started, falling to 0 as it runs out.
    var progress: Double {
        guard duration > 0 else { return 0 }
        return min(1, max(0, remaining / duration))
    }

    /// The last two seconds flicker so the player knows it's about to end.
    var isEnding: Bool { isActive && remaining <= 2 }

    static let off = FeverDisplay(remaining: 0, duration: GameConstants.feverDuration)
}

/// How the marquee bulbs light up: normally alternating gold and cream; during
/// Fever a chase of hot colours runs along them.
nonisolated enum MarqueeChase {
    static let speed: Double = 9
    static let colourCount = 3

    /// Which colour (0..<colourCount) bulb `index` shows at `time`.
    static func colourIndex(bulb index: Int, at time: TimeInterval, isFever: Bool) -> Int {
        guard isFever else { return index.isMultiple(of: 2) ? 0 : 1 }
        let step = Int((time * speed).rounded(.down))
        return ((index - step) % colourCount + colourCount) % colourCount
    }
}
