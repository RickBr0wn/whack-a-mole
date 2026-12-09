import CoreGraphics
import Foundation

/// The small, per-mole motions that make a mole feel alive while it's up:
/// blinks at irregular 2–4s gaps, a gentle bob, and the squash & stretch of
/// the pop-up. Seeded from the mole's id so two moles never blink in sync.
nonisolated struct MoleIdleMotion: Equatable, Sendable {
    static let blinkGap: ClosedRange<TimeInterval> = 2...4
    static let blinkDuration: TimeInterval = 0.12
    static let bobPeriod: TimeInterval = 1.6
    static let scheduleHorizon: TimeInterval = 30

    let blinkStarts: [TimeInterval]
    let bobPhase: Double

    init(seed: UInt64) {
        var generator = SeededGenerator(seed: seed)
        var starts: [TimeInterval] = []
        var time = Double.random(in: Self.blinkGap, using: &generator)
        while time < Self.scheduleHorizon {
            starts.append(time)
            time += Double.random(in: Self.blinkGap, using: &generator)
        }
        blinkStarts = starts
        bobPhase = Double.random(in: 0..<(2 * .pi), using: &generator)
    }

    init(moleID: UUID) {
        let seed = withUnsafeBytes(of: moleID.uuid) { $0.load(as: UInt64.self) }
        self.init(seed: seed)
    }

    func isBlinking(at elapsed: TimeInterval) -> Bool {
        blinkStarts.contains { elapsed >= $0 && elapsed < $0 + Self.blinkDuration }
    }

    /// Vertical offset as a fraction of the mole's size (negative is up).
    func bobOffset(at elapsed: TimeInterval, amplitude: Double = 0.025) -> Double {
        sin(elapsed * 2 * .pi / Self.bobPeriod + bobPhase) * amplitude
    }
}

/// Keyframes for the pop-up, as (scaleX, scaleY, duration) steps. The mole
/// starts squashed, overshoots tall to 1.15, settles a little squat, then rests.
nonisolated enum MolePopCurve {
    struct Step: Equatable, Sendable {
        let scaleX: Double
        let scaleY: Double
        let duration: TimeInterval
    }

    static let peakStretch = 1.15

    static let steps: [Step] = [
        Step(scaleX: 1.12, scaleY: 0.82, duration: 0.0),
        Step(scaleX: 0.9, scaleY: peakStretch, duration: 0.14),
        Step(scaleX: 1.05, scaleY: 0.95, duration: 0.1),
        Step(scaleX: 1.0, scaleY: 1.0, duration: 0.12),
    ]

    static var totalDuration: TimeInterval { steps.map(\.duration).reduce(0, +) }
}

/// Where a golden mole's glints are and how bright, over time. Each glint
/// grows and shrinks on its own beat so they never all flash at once.
nonisolated enum SparkleField {
    struct Sparkle: Equatable {
        let x: CGFloat
        let y: CGFloat
        let scale: CGFloat
    }

    static let anchors: [(x: CGFloat, y: CGFloat, phase: Double)] = [
        (0.16, 0.22, 0), (0.86, 0.3, 0.35), (0.22, 0.62, 0.6), (0.82, 0.7, 0.15), (0.5, 0.02, 0.8),
    ]
    static let period: TimeInterval = 0.9

    static func sparkles(at time: TimeInterval) -> [Sparkle] {
        anchors.map { anchor in
            let cycle = (time / period + anchor.phase).truncatingRemainder(dividingBy: 1)
            let progress = cycle < 0 ? cycle + 1 : cycle
            return Sparkle(x: anchor.x, y: anchor.y, scale: CGFloat(max(0, sin(progress * .pi))))
        }
    }
}

/// Puffs of breath that leave an ice mole's mouth, drift sideways and up,
/// swell and fade. Staggered so there's always one on its way out.
nonisolated enum FrostBreath {
    struct Puff: Equatable {
        let x: CGFloat
        let y: CGFloat
        let diameter: CGFloat
        let opacity: Double
    }

    static let period: TimeInterval = 1.4
    static let count = 3
    static let mouth = CGPoint(x: 0.4, y: 0.55)

    static func puffs(at time: TimeInterval) -> [Puff] {
        (0..<count).map { index in
            let raw = (time / period + Double(index) / Double(count)).truncatingRemainder(dividingBy: 1)
            let progress = raw < 0 ? raw + 1 : raw
            let t = CGFloat(progress)
            return Puff(
                x: mouth.x - 0.3 * t,
                y: mouth.y - 0.12 * t,
                diameter: 0.06 + 0.12 * t,
                opacity: progress < 0.15 ? progress / 0.15 : 1 - (progress - 0.15) / 0.85
            )
        }
    }
}
