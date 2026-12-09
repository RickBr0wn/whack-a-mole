import Foundation

/// What the round clock shows: a countdown for timed rounds (counting up for
/// untimed ones), and whether it's in the urgent final stretch.
nonisolated struct RoundTimerDisplay: Equatable, Sendable {
    let timeRemaining: TimeInterval?
    let elapsed: TimeInterval
    var freezeRemaining: TimeInterval = 0

    var isFrozen: Bool { freezeRemaining > 0 && timeRemaining != nil }

    /// Whole seconds as m:ss. A countdown rounds up, so it reads 1:00 at the
    /// start and only shows 0:00 once time has truly run out.
    var text: String {
        let seconds = timeRemaining.map { Int($0.rounded(.up)) } ?? Int(elapsed.rounded(.down))
        let clamped = max(0, seconds)
        return String(format: "%d:%02d", clamped / 60, clamped % 60)
    }

    var isUrgent: Bool {
        guard let timeRemaining, !isFrozen else { return false }
        return timeRemaining > 0 && timeRemaining <= GameConstants.urgentTimeRemaining
    }

    /// 0...1 pulse strength: peaks as each urgent second ticks over, then eases off.
    var pulse: Double {
        guard isUrgent, let timeRemaining else { return 0 }
        let intoSecond = timeRemaining.rounded(.up) - timeRemaining
        return max(0, 1 - intoSecond / 0.35)
    }
}
