import XCTest
@testable import whack_a_mole

final class RoundTimerDisplayTests: XCTestCase {

    func test_countdown_readsOneMinute_atTheStart() {
        XCTAssertEqual(RoundTimerDisplay(timeRemaining: 60, elapsed: 0).text, "1:00")
    }

    func test_countdown_roundsUp_soZeroOnlyShowsWhenTimeIsUp() {
        XCTAssertEqual(RoundTimerDisplay(timeRemaining: 59.2, elapsed: 0.8).text, "1:00")
        XCTAssertEqual(RoundTimerDisplay(timeRemaining: 42.01, elapsed: 0).text, "0:43")
        XCTAssertEqual(RoundTimerDisplay(timeRemaining: 0.3, elapsed: 0).text, "0:01")
        XCTAssertEqual(RoundTimerDisplay(timeRemaining: 0, elapsed: 0).text, "0:00")
    }

    func test_untimedRound_countsUp_inWholeSeconds() {
        XCTAssertEqual(RoundTimerDisplay(timeRemaining: nil, elapsed: 83.9).text, "1:23")
    }

    func test_urgent_onlyInTheFinalTenSeconds_andNotOnceOver() {
        XCTAssertFalse(RoundTimerDisplay(timeRemaining: 10.5, elapsed: 0).isUrgent)
        XCTAssertTrue(RoundTimerDisplay(timeRemaining: 10, elapsed: 0).isUrgent)
        XCTAssertTrue(RoundTimerDisplay(timeRemaining: 0.2, elapsed: 0).isUrgent)
        XCTAssertFalse(RoundTimerDisplay(timeRemaining: 0, elapsed: 0).isUrgent)
        XCTAssertFalse(RoundTimerDisplay(timeRemaining: nil, elapsed: 59).isUrgent)
    }

    func test_pulse_peaksAsEachUrgentSecondTicksOver_thenEasesOff() {
        XCTAssertEqual(RoundTimerDisplay(timeRemaining: 8, elapsed: 0).pulse, 1, accuracy: 1e-9)
        XCTAssertGreaterThan(RoundTimerDisplay(timeRemaining: 7.9, elapsed: 0).pulse, 0)
        XCTAssertEqual(RoundTimerDisplay(timeRemaining: 7.5, elapsed: 0).pulse, 0, accuracy: 1e-9)
    }

    func test_pulse_isZero_whenNotUrgent() {
        XCTAssertEqual(RoundTimerDisplay(timeRemaining: 30, elapsed: 0).pulse, 0)
    }
}
