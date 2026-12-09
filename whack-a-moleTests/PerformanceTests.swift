import os
import XCTest
@testable import whack_a_mole

/// A frame clock that counts how many loop tasks are currently waiting on it,
/// so a test can see a task that should have ended but didn't.
final class CountingFrameClock: FrameClock, Sendable {
    private let waiting = OSAllocatedUnfairLock(initialState: 0)

    var waitingTasks: Int { waiting.withLock { $0 } }

    func now() -> TimeInterval { 0 }

    func waitForNextFrame() async throws {
        waiting.withLock { $0 += 1 }
        defer { waiting.withLock { $0 -= 1 } }
        try await Task.sleep(for: .seconds(3_600))
    }
}

@MainActor
final class PerformanceTests: XCTestCase {

    private func settle(until condition: () -> Bool) async {
        for _ in 0..<200 where !condition() {
            try? await Task.sleep(for: .milliseconds(5))
        }
    }

    private func makeGame(clock: FrameClock) -> GameViewModel {
        GameViewModel(scoreViewModel: ScoreViewModel(), audioManager: makeSilentAudioManager(), loop: GameLoop(clock: clock))
    }

    func test_twentyRestarts_leaveExactlyOneLoopTask() async {
        let clock = CountingFrameClock()
        let game = makeGame(clock: clock)

        game.start()
        for _ in 0..<20 { game.restart() }
        await settle { clock.waitingTasks == 1 }

        XCTAssertEqual(clock.waitingTasks, 1)
        game.stop()
    }

    func test_stoppingTheGame_endsItsLoopTask() async {
        let clock = CountingFrameClock()
        let game = makeGame(clock: clock)

        game.start()
        await settle { clock.waitingTasks == 1 }
        game.stop()
        await settle { clock.waitingTasks == 0 }

        XCTAssertEqual(clock.waitingTasks, 0)
    }

    func test_aFinishedGame_isFreed() async {
        let clock = CountingFrameClock()
        weak var released: GameViewModel?

        do {
            let game = makeGame(clock: clock)
            released = game
            for _ in 0..<20 { game.restart() }
            game.stop()
        }
        await settle { released == nil && clock.waitingTasks == 0 }

        XCTAssertNil(released, "a running loop or a stray task is keeping the game alive")
    }

    func test_particles_neverExceedTheCap() {
        var system = ParticleSystem()

        for burst in 0..<40 {
            system.emit(.explosion, at: .zero, time: Double(burst) * 0.02)
        }

        XCTAssertEqual(system.particles.count, ParticleSystem.maxParticles)
    }

    func test_particleCap_dropsTheOldestFirst() {
        var system = ParticleSystem()

        for burst in 0..<40 {
            system.emit(.explosion, at: .zero, time: Double(burst) * 0.02)
        }

        XCTAssertEqual(system.particles.last?.birth, 39 * 0.02)
        XCTAssertGreaterThan(system.particles.first?.birth ?? 0, 0)
    }

    func test_emitting_prunesDeadParticles() {
        var system = ParticleSystem()

        system.emit(.hit, at: .zero, time: 0)
        system.emit(.miss, at: .zero, time: 5)

        XCTAssertTrue(system.particles.allSatisfy { $0.birth == 5 })
    }
}
