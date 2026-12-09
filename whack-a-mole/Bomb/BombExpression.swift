import Foundation

nonisolated enum BombExpression: CaseIterable, Sendable {
    case menacing
    case exploded
}

/// Timing for the Bomb Mole's warning signals: red eyes that blink on and off
/// and a fuse spark that flickers in size.
nonisolated enum BombSignals {
    static let eyeBlinkPeriod: TimeInterval = 0.5
    static let sparkFlickerPeriod: TimeInterval = 0.12

    static func eyesGlowing(at elapsed: TimeInterval) -> Bool {
        elapsed.truncatingRemainder(dividingBy: eyeBlinkPeriod) < eyeBlinkPeriod * 0.7
    }

    /// Spark scale cycling between 0.75 and 1.25.
    static func sparkScale(at elapsed: TimeInterval) -> Double {
        1 + 0.25 * sin(elapsed / sparkFlickerPeriod * 2 * .pi)
    }
}
