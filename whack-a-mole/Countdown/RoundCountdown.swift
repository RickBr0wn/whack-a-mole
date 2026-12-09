import Foundation

nonisolated enum CountdownBeat: Equatable, Sendable {
    case number(Int)
    case whack

    var text: String {
        switch self {
        case .number(let value): "\(value)"
        case .whack: String(localized: "WHACK!")
        }
    }
}

/// "3, 2, 1, WHACK!" before a round. The engine is held for the numbers and
/// released the moment String(localized: "WHACK!") lands, so the word and the first spawn arrive
/// together.
nonisolated struct RoundCountdown: Equatable, Sendable {
    let count: Int
    let beatDuration: TimeInterval
    let whackDuration: TimeInterval

    static let standard = RoundCountdown(count: 3, beatDuration: 0.7, whackDuration: 0.6)
    static let none = RoundCountdown(count: 0, beatDuration: 0, whackDuration: 0)

    var holdDuration: TimeInterval { Double(count) * beatDuration }
    var totalDuration: TimeInterval { count == 0 ? 0 : holdDuration + whackDuration }

    func beat(at elapsed: TimeInterval) -> CountdownBeat? {
        guard elapsed >= 0, elapsed < totalDuration else { return nil }
        if elapsed >= holdDuration { return .whack }
        let index = Int((elapsed / beatDuration).rounded(.down))
        return .number(count - index)
    }

    /// How far through the current beat we are, 0 to 1.
    func beatProgress(at elapsed: TimeInterval) -> Double {
        guard let beat = beat(at: elapsed) else { return 1 }
        switch beat {
        case .number:
            return elapsed.truncatingRemainder(dividingBy: beatDuration) / beatDuration
        case .whack:
            return (elapsed - holdDuration) / whackDuration
        }
    }

    func holdsEngine(at elapsed: TimeInterval) -> Bool {
        elapsed + 1e-9 < holdDuration
    }
}
