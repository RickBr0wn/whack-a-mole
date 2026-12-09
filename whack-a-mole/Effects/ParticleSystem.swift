import CoreGraphics
import Foundation

nonisolated enum ParticleKind: Equatable, Sendable {
    case star
    case dirt
    case dust
    case coin
    case snowflake
}

/// A particle's launch conditions. Where it is later is computed from these
/// and the elapsed time, so nothing is simulated frame by frame.
nonisolated struct Particle: Equatable, Sendable {
    let kind: ParticleKind
    let origin: CGPoint
    let velocity: CGVector
    let gravity: CGFloat
    let spin: Double
    let size: CGFloat
    let birth: TimeInterval
    let lifetime: TimeInterval
    let tint: Int

    struct State: Equatable {
        let position: CGPoint
        let rotation: Double
        let opacity: Double
        let scale: CGFloat
    }

    func isAlive(at time: TimeInterval) -> Bool {
        let age = time - birth
        return age >= 0 && age < lifetime
    }

    func state(at time: TimeInterval) -> State {
        let age = max(0, min(time - birth, lifetime))
        let t = CGFloat(age)
        let progress = age / lifetime
        let position = CGPoint(
            x: origin.x + velocity.dx * t,
            y: origin.y + velocity.dy * t + 0.5 * gravity * t * t
        )
        let scale: CGFloat = kind == .dust ? 0.6 + 0.8 * CGFloat(progress) : 1.0 - 0.4 * CGFloat(progress)
        return State(position: position, rotation: spin * age, opacity: 1 - progress * progress, scale: scale)
    }
}

nonisolated enum ParticleBurst: Equatable, Sendable {
    /// Stars and dirt chunks thrown up from a whacked mole.
    case hit
    /// A puff of dust where the hammer struck empty ground.
    case miss
    /// Everything at once, bigger, for a bomb.
    case explosion
    /// A fountain of gold coins and stars for a golden mole.
    case coins
    /// Snowflakes and ice glints for an ice mole.
    case frost

    /// The big, screen-filling bursts that Reduce Motion turns off.
    var isLarge: Bool {
        switch self {
        case .explosion, .coins, .frost: true
        case .hit, .miss: false
        }
    }
}

/// All live particles. Bursts are emitted from a seeded generator so the same
/// sequence of bursts always produces the same particles.
nonisolated struct ParticleSystem: Equatable, Sendable {
    static let gravity: CGFloat = 900
    /// A Fever streak of explosions could otherwise pile up hundreds of
    /// particles; past this the oldest (most faded) ones go first.
    static let maxParticles = 160

    private(set) var particles: [Particle] = []
    private var generator: SeededGenerator

    init(seed: UInt64 = 1) {
        generator = SeededGenerator(seed: seed)
    }

    var isEmpty: Bool { particles.isEmpty }

    /// `scale` sizes the burst to the board (1 is a 120pt-wide hole).
    /// Dust floats up and snow drifts down; everything else falls like a rock.
    static func gravity(for kind: ParticleKind) -> CGFloat {
        switch kind {
        case .dust: -40
        case .snowflake: gravity * 0.3
        case .star, .dirt, .coin: gravity
        }
    }

    mutating func emit(_ burst: ParticleBurst, at point: CGPoint, time: TimeInterval, scale: CGFloat = 1) {
        switch burst {
        case .hit:
            emit(kind: .star, count: 5, at: point, time: time, scale: scale, speed: 260...420, spread: 1.1, lifetime: 0.55...0.75)
            emit(kind: .dirt, count: 7, at: point, time: time, scale: scale, speed: 180...340, spread: 1.4, lifetime: 0.45...0.65)
        case .miss:
            emit(kind: .dust, count: 6, at: point, time: time, scale: scale, speed: 40...110, spread: 2.6, lifetime: 0.4...0.6)
        case .frost:
            emit(kind: .snowflake, count: 12, at: point, time: time, scale: scale, speed: 220...400, spread: 2.2, lifetime: 0.7...1.0)
            emit(kind: .star, count: 4, at: point, time: time, scale: scale, speed: 240...380, spread: 1.4, lifetime: 0.5...0.7)
        case .coins:
            emit(kind: .coin, count: 10, at: point, time: time, scale: scale, speed: 340...520, spread: 1.3, lifetime: 0.7...0.95)
            emit(kind: .star, count: 6, at: point, time: time, scale: scale, speed: 260...420, spread: 1.6, lifetime: 0.55...0.75)
        case .explosion:
            emit(kind: .star, count: 10, at: point, time: time, scale: scale * 1.3, speed: 320...560, spread: 2.4, lifetime: 0.6...0.9)
            emit(kind: .dirt, count: 12, at: point, time: time, scale: scale * 1.2, speed: 240...460, spread: 2.8, lifetime: 0.6...0.85)
            emit(kind: .dust, count: 10, at: point, time: time, scale: scale * 1.6, speed: 60...160, spread: 3.1, lifetime: 0.6...0.9)
        }
        prune(at: time)
        if particles.count > Self.maxParticles {
            particles.removeFirst(particles.count - Self.maxParticles)
        }
    }

    mutating func prune(at time: TimeInterval) {
        particles.removeAll { time - $0.birth >= $0.lifetime }
    }

    func liveParticles(at time: TimeInterval) -> [Particle] {
        particles.filter { $0.isAlive(at: time) }
    }

    /// Particles launch in a fan centred on straight up; `spread` is the fan's
    /// full width in radians.
    private mutating func emit(
        kind: ParticleKind,
        count: Int,
        at point: CGPoint,
        time: TimeInterval,
        scale: CGFloat,
        speed: ClosedRange<Double>,
        spread: Double,
        lifetime: ClosedRange<Double>
    ) {
        for _ in 0..<count {
            let angle = -Double.pi / 2 + Double.random(in: -spread / 2...spread / 2, using: &generator)
            let launchSpeed = Double.random(in: speed, using: &generator) * Double(scale)
            let baseSize: CGFloat = switch kind {
            case .star: 26
            case .dirt: 13
            case .dust: 22
            case .coin: 20
            case .snowflake: 22
            }
            particles.append(Particle(
                kind: kind,
                origin: point,
                velocity: CGVector(dx: cos(angle) * launchSpeed, dy: sin(angle) * launchSpeed),
                gravity: Self.gravity(for: kind) * scale,
                spin: Double.random(in: -9...9, using: &generator),
                size: baseSize * scale * CGFloat(Double.random(in: 0.7...1.2, using: &generator)),
                birth: time,
                lifetime: Double.random(in: lifetime, using: &generator),
                tint: Int.random(in: 0..<3, using: &generator)
            ))
        }
    }
}
