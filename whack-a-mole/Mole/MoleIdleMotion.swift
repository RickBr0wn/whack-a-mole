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
