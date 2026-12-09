import XCTest
@testable import whack_a_mole

private final class ManualFrameClock: FrameClock {
    var currentTime: TimeInterval = 100

    func now() -> TimeInterval { currentTime }

    func waitForNextFrame() async throws {
        try await Task.sleep(for: .seconds(3_600))
    }
}

@MainActor
final class GameLoopTests: XCTestCase {

    private var clock: ManualFrameClock!
    private var loop: GameLoop!
    private var ticks: [TimeInterval] = []

    override func setUp() {
        super.setUp()
        clock = ManualFrameClock()
        loop = GameLoop(clock: clock)
        ticks = []
    }

    override func tearDown() {
        loop.stop()
        super.tearDown()
    }

    private func startLoop() {
        loop.start { [weak self] delta in self?.ticks.append(delta) }
    }

    func test_start_setsRunning_andNotPaused() {
        startLoop()

        XCTAssertTrue(loop.isRunning)
        XCTAssertFalse(loop.isPaused)
    }

    func test_processFrame_reportsElapsedTimeSinceLastFrame() {
        startLoop()

        clock.currentTime += 0.016
        loop.processFrame()
        clock.currentTime += 0.020
        loop.processFrame()

        XCTAssertEqual(ticks.count, 2)
        XCTAssertEqual(ticks[0], 0.016, accuracy: 0.000_1)
        XCTAssertEqual(ticks[1], 0.020, accuracy: 0.000_1)
    }

    func test_processFrame_capsLongStalls() {
        startLoop()

        clock.currentTime += 5
        loop.processFrame()

        XCTAssertEqual(ticks, [GameLoop.maxFrameDelta])
    }

    func test_processFrame_skipsZeroDelta() {
        startLoop()

        loop.processFrame()

        XCTAssertTrue(ticks.isEmpty)
    }

    func test_pause_stopsTicks() {
        startLoop()
        loop.pause()

        clock.currentTime += 0.5
        loop.processFrame()

        XCTAssertTrue(loop.isPaused)
        XCTAssertTrue(ticks.isEmpty)
    }

    func test_resume_doesNotCountPausedTime() {
        startLoop()
        loop.pause()
        clock.currentTime += 10

        loop.resume()
        clock.currentTime += 0.016
        loop.processFrame()

        XCTAssertFalse(loop.isPaused)
        XCTAssertEqual(ticks.count, 1)
        XCTAssertEqual(ticks[0], 0.016, accuracy: 0.000_1)
    }

    func test_pause_beforeStart_isIgnored() {
        loop.pause()

        XCTAssertFalse(loop.isPaused)
    }

    func test_stop_preventsFurtherTicks() {
        startLoop()
        loop.stop()

        clock.currentTime += 0.016
        loop.processFrame()

        XCTAssertFalse(loop.isRunning)
        XCTAssertTrue(ticks.isEmpty)
    }

    func test_start_again_replacesTickHandler() {
        var firstHandlerTicks = 0
        loop.start { _ in firstHandlerTicks += 1 }
        startLoop()

        clock.currentTime += 0.016
        loop.processFrame()

        XCTAssertEqual(firstHandlerTicks, 0)
        XCTAssertEqual(ticks.count, 1)
    }

    func test_realClock_drivesTicksAutomatically() async {
        let realLoop = GameLoop(clock: ContinuousFrameClock(framesPerSecond: 120))
        let ticked = expectation(description: "loop ticks on its own")
        ticked.assertForOverFulfill = false
        realLoop.start { _ in ticked.fulfill() }

        await fulfillment(of: [ticked], timeout: 1)
        realLoop.stop()
    }
}
