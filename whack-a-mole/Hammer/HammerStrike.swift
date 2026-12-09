import CoreGraphics
import Foundation

/// A swing of the hammer at a hole. `touch` is where in the cell the finger
/// landed, as a fraction of the cell's width and height (nil for taps that
/// didn't come from a finger, such as autoplay, which aim at the hole).
nonisolated struct HammerStrike: Identifiable, Equatable, Sendable {
    let id: UUID
    let position: GridPosition
    let touch: CGPoint?

    init(id: UUID = UUID(), position: GridPosition, touch: CGPoint? = nil) {
        self.id = id
        self.position = position
        self.touch = touch
    }
}

/// The most recent strikes still on screen, oldest first. Capped so fast
/// tapping can't pile up unlimited hammer views.
nonisolated struct HammerStrikeQueue: Equatable, Sendable {
    static let capacity = 4

    private(set) var strikes: [HammerStrike] = []

    mutating func add(_ strike: HammerStrike) {
        guard !strikes.contains(where: { $0.id == strike.id }) else { return }
        strikes.append(strike)
        if strikes.count > Self.capacity {
            strikes.removeFirst(strikes.count - Self.capacity)
        }
    }
}

/// The hammer's swing as keyframes: raised back, a fast chop down to the
/// impact angle, a squash of the head on contact, a small rebound, then a fade.
nonisolated enum HammerSwingCurve {
    struct Pose: Equatable, Sendable {
        let angle: Double
        let squash: Double
        let opacity: Double
        let duration: TimeInterval
    }

    static let raisedAngle = 48.0
    static let impactAngle = 0.0

    static let poses: [Pose] = [
        Pose(angle: raisedAngle, squash: 1, opacity: 1, duration: 0),
        Pose(angle: impactAngle, squash: 1, opacity: 1, duration: 0.07),
        Pose(angle: impactAngle, squash: 0.72, opacity: 1, duration: 0.04),
        Pose(angle: 12, squash: 1, opacity: 1, duration: 0.1),
        Pose(angle: 18, squash: 1, opacity: 0, duration: 0.13),
    ]

    static var timeToImpact: TimeInterval { poses.prefix(2).map(\.duration).reduce(0, +) }
    static var totalDuration: TimeInterval { poses.map(\.duration).reduce(0, +) }
}
