import XCTest
@testable import whack_a_mole

final class ParticleTests: XCTestCase {

    private func particle(gravity: CGFloat = 0, kind: ParticleKind = .dirt) -> Particle {
        Particle(
            kind: kind, origin: CGPoint(x: 10, y: 20), velocity: CGVector(dx: 100, dy: -200),
            gravity: gravity, spin: 2, size: 10, birth: 5, lifetime: 0.5, tint: 0
        )
    }

    func test_state_atBirth_isAtOriginAndOpaque() {
        let state = particle().state(at: 5)

        XCTAssertEqual(state.position, CGPoint(x: 10, y: 20))
        XCTAssertEqual(state.opacity, 1)
        XCTAssertEqual(state.rotation, 0)
    }

    func test_state_movesAtItsVelocity() {
        let state = particle().state(at: 5.25)

        XCTAssertEqual(state.position.x, 35, accuracy: 0.001)
        XCTAssertEqual(state.position.y, -30, accuracy: 0.001)
        XCTAssertEqual(state.rotation, 0.5, accuracy: 0.001)
    }

    func test_gravity_pullsDownQuadratically() {
        let withGravity = particle(gravity: 800).state(at: 5.25)
        let without = particle().state(at: 5.25)

        XCTAssertEqual(withGravity.position.y - without.position.y, 0.5 * 800 * 0.25 * 0.25, accuracy: 0.001)
    }

    func test_opacity_fadesToZero_overItsLifetime() {
        XCTAssertGreaterThan(particle().state(at: 5.2).opacity, particle().state(at: 5.4).opacity)
        XCTAssertEqual(particle().state(at: 5.5).opacity, 0, accuracy: 0.0001)
    }

    func test_isAlive_onlyDuringItsLifetime() {
        XCTAssertFalse(particle().isAlive(at: 4.9))
        XCTAssertTrue(particle().isAlive(at: 5))
        XCTAssertTrue(particle().isAlive(at: 5.49))
        XCTAssertFalse(particle().isAlive(at: 5.5))
    }

    func test_dust_grows_whileOtherParticlesShrink() {
        XCTAssertGreaterThan(particle(kind: .dust).state(at: 5.4).scale, 1)
        XCTAssertLessThan(particle(kind: .star).state(at: 5.4).scale, 1)
    }
}

final class ParticleSystemTests: XCTestCase {

    func test_hitBurst_emitsStarsAndDirt_launchingUpward() {
        var system = ParticleSystem(seed: 3)

        system.emit(.hit, at: CGPoint(x: 100, y: 100), time: 0)

        let kinds = Set(system.particles.map(\.kind))
        XCTAssertEqual(kinds, [.star, .dirt])
        XCTAssertTrue(system.particles.allSatisfy { $0.velocity.dy < 0 })
        XCTAssertTrue(system.particles.allSatisfy { $0.origin == CGPoint(x: 100, y: 100) })
    }

    func test_missBurst_isOnlyDust_thatFloatsUp() {
        var system = ParticleSystem(seed: 3)

        system.emit(.miss, at: .zero, time: 0)

        XCTAssertTrue(system.particles.allSatisfy { $0.kind == .dust && $0.gravity < 0 })
    }

    func test_explosion_isBiggerThanAHit() {
        var hit = ParticleSystem(seed: 3)
        var explosion = ParticleSystem(seed: 3)

        hit.emit(.hit, at: .zero, time: 0)
        explosion.emit(.explosion, at: .zero, time: 0)

        XCTAssertGreaterThan(explosion.particles.count, hit.particles.count)
    }

    func test_scale_scalesSpeedSizeAndGravity() {
        var normal = ParticleSystem(seed: 9)
        var doubled = ParticleSystem(seed: 9)

        normal.emit(.hit, at: .zero, time: 0, scale: 1)
        doubled.emit(.hit, at: .zero, time: 0, scale: 2)

        XCTAssertEqual(doubled.particles[0].size, normal.particles[0].size * 2, accuracy: 0.001)
        XCTAssertEqual(doubled.particles[0].velocity.dy, normal.particles[0].velocity.dy * 2, accuracy: 0.001)
        XCTAssertEqual(doubled.particles[0].gravity, normal.particles[0].gravity * 2, accuracy: 0.001)
    }

    func test_sameSeed_givesSameParticles() {
        var a = ParticleSystem(seed: 11)
        var b = ParticleSystem(seed: 11)

        a.emit(.hit, at: .zero, time: 0)
        b.emit(.hit, at: .zero, time: 0)

        XCTAssertEqual(a.particles, b.particles)
    }

    func test_prune_removesOnlyExpiredParticles() {
        var system = ParticleSystem(seed: 3)
        system.emit(.miss, at: .zero, time: 0)
        system.emit(.miss, at: .zero, time: 10)

        system.prune(at: 10.1)

        XCTAssertTrue(system.particles.allSatisfy { $0.birth == 10 })
        XCTAssertFalse(system.isEmpty)
    }

    func test_liveParticles_excludesUnbornAndDead() {
        var system = ParticleSystem(seed: 3)
        system.emit(.miss, at: .zero, time: 1)

        XCTAssertTrue(system.liveParticles(at: 0.5).isEmpty)
        XCTAssertEqual(system.liveParticles(at: 1.1).count, system.particles.count)
        XCTAssertTrue(system.liveParticles(at: 5).isEmpty)
    }
}

final class BoardEffectLogTests: XCTestCase {

    private let spot = GridPosition(column: 1, row: 1)

    func test_burstMapping() {
        XCTAssertEqual(BoardEffect.burst(for: .hit(id: UUID(), kind: .mole, position: spot, points: 100))?.0, .hit)
        XCTAssertEqual(BoardEffect.burst(for: .cracked(id: UUID(), position: spot))?.0, .hit)
        XCTAssertEqual(BoardEffect.burst(for: .emptyTap(position: spot))?.0, .miss)
        XCTAssertEqual(BoardEffect.burst(for: .bombHit(id: UUID(), position: spot))?.0, .explosion)
        XCTAssertNil(BoardEffect.burst(for: .levelUp(level: 2)))
        XCTAssertNil(BoardEffect.burst(for: .escaped(id: UUID(), kind: .mole, position: spot)))
    }

    func test_record_numbersEffectsInOrder_skippingEventsWithoutAnEffect() {
        var log = BoardEffectLog()

        log.record([.emptyTap(position: spot), .comboChanged(from: 1, to: 0), .emptyTap(position: spot)])

        XCTAssertEqual(log.effects.map(\.id), [0, 1])
    }

    func test_effectsAfter_returnsOnlyNewerEffects() {
        var log = BoardEffectLog()
        log.record([.emptyTap(position: spot)])
        log.record([.emptyTap(position: spot), .emptyTap(position: spot)])

        XCTAssertEqual(log.effects(after: 0).map(\.id), [1, 2])
        XCTAssertEqual(log.effects(after: nil).count, 3)
    }

    func test_record_keepsOnlyTheMostRecent() {
        var log = BoardEffectLog()

        log.record(Array(repeating: .emptyTap(position: spot), count: BoardEffectLog.capacity + 3))

        XCTAssertEqual(log.effects.count, BoardEffectLog.capacity)
        XCTAssertEqual(log.effects.last?.id, BoardEffectLog.capacity + 2)
    }
}
