import CoreGraphics
import Foundation

/// Trauma-based camera shake. Impacts add trauma (0...1), which drains at a
/// steady rate; the shake's strength is trauma squared, so big hits are
/// violent and small ones barely move the screen, and everything settles
/// smoothly rather than stopping dead.
nonisolated struct ScreenShake: Equatable, Sendable {
    struct Offset: Equatable {
        let x: CGFloat
        let y: CGFloat
        let rotation: Double

        static let zero = Offset(x: 0, y: 0, rotation: 0)
    }

    static let decayPerSecond = 1.8
    static let maxTranslation: CGFloat = 18
    static let maxRotationDegrees = 2.5

    private var trauma: Double = 0
    private var updatedAt: TimeInterval = 0

    func trauma(at time: TimeInterval) -> Double {
        max(0, trauma - Self.decayPerSecond * max(0, time - updatedAt))
    }

    func isSettled(at time: TimeInterval) -> Bool {
        trauma(at: time) == 0
    }

    /// When the current shake will have fully settled.
    var settlesAt: TimeInterval {
        updatedAt + trauma / Self.decayPerSecond
    }

    mutating func add(_ amount: Double, at time: TimeInterval) {
        trauma = min(1, trauma(at: time) + max(0, amount))
        updatedAt = time
    }

    func offset(at time: TimeInterval) -> Offset {
        let strength = pow(trauma(at: time), 2)
        guard strength > 0 else { return .zero }
        return Offset(
            x: Self.maxTranslation * CGFloat(strength * Self.noise(time, frequency: 27, phase: 0)),
            y: Self.maxTranslation * CGFloat(strength * Self.noise(time, frequency: 31, phase: 1.7)),
            rotation: Self.maxRotationDegrees * strength * Self.noise(time, frequency: 23, phase: 3.1)
        )
    }

    /// Smooth pseudo-random wobble in -1...1: two incommensurate sines, so the
    /// motion never visibly repeats within a shake.
    static func noise(_ time: TimeInterval, frequency: Double, phase: Double) -> Double {
        (sin(time * frequency + phase) + sin(time * frequency * 1.618 + phase * 2.3)) / 2
    }
}

/// How hard each kind of impact shakes the screen.
nonisolated enum ShakeTrauma {
    static let bomb = 0.85
    static let heavyHit = 0.45

    static func amount(for event: GameEvent) -> Double {
        switch event {
        case .bombHit, .bossDefeated:
            bomb
        case .bossAppeared:
            heavyHit
        case .bossHit:
            0.25
        case .hit, .cracked, .spawned, .escaped, .emptyTap, .comboChanged, .levelUp, .roundEnded, .heartLost, .feverStarted, .feverEnded, .perfect,
             .bossHopped, .bossEscaped:
            0
        }
    }
}
