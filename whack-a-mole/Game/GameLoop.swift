import Foundation

protocol FrameClock {
    func now() -> TimeInterval
    func waitForNextFrame() async throws
}

nonisolated struct ContinuousFrameClock: FrameClock {
    private let clock = ContinuousClock()
    private let origin: ContinuousClock.Instant
    private let frameDuration: Duration

    init(framesPerSecond: Int = 60) {
        self.origin = clock.now
        self.frameDuration = .seconds(1) / framesPerSecond
    }

    func now() -> TimeInterval {
        let elapsed = origin.duration(to: clock.now)
        return Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
    }

    func waitForNextFrame() async throws {
        try await clock.sleep(for: frameDuration)
    }
}

/// Drives the game with measured frame deltas from a single task, replacing
/// one sleeping task per occupant. Deltas are capped so a long stall (debugger,
/// backgrounding) can't fast-forward the round, and paused time is never counted.
@MainActor
final class GameLoop {
    static let maxFrameDelta: TimeInterval = 0.25

    private let clock: FrameClock
    private var task: Task<Void, Never>?
    private var lastFrameTime: TimeInterval = 0
    private var onTick: (TimeInterval) -> Void = { _ in }

    private(set) var isRunning = false
    private(set) var isPaused = false

    init(clock: FrameClock = ContinuousFrameClock()) {
        self.clock = clock
    }

    func start(onTick: @escaping (TimeInterval) -> Void) {
        stop()
        self.onTick = onTick
        isRunning = true
        isPaused = false
        lastFrameTime = clock.now()
        task = Task { [weak self] in
            while !Task.isCancelled {
                guard let clock = self?.clock else { return }
                do {
                    try await clock.waitForNextFrame()
                } catch {
                    return
                }
                self?.processFrame()
            }
        }
    }

    func pause() {
        guard isRunning else { return }
        isPaused = true
    }

    func resume() {
        guard isRunning, isPaused else { return }
        isPaused = false
        lastFrameTime = clock.now()
    }

    func stop() {
        task?.cancel()
        task = nil
        isRunning = false
        isPaused = false
    }

    func processFrame() {
        guard isRunning else { return }
        let now = clock.now()
        let delta = min(max(0, now - lastFrameTime), Self.maxFrameDelta)
        lastFrameTime = now
        guard !isPaused, delta > 0 else { return }
        onTick(delta)
    }
}
