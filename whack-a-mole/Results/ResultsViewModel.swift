import Foundation
import Observation

/// When each part of the results screen appears, as a function of time since
/// it opened: the score counts up, then the stars land one by one, then the
/// "NEW BEST!" ribbon slaps on.
nonisolated struct ResultsTimeline: Equatable, Sendable {
    /// Each star dings a step higher (root, major third, fifth), so three
    /// stars land as a little rising chord.
    static func starDingPitch(star: Int) -> Double {
        let semitones = [0, 4, 7]
        return pow(2, Double(semitones[min(max(star, 1), semitones.count) - 1]) / 12)
    }

    let finalScore: Int
    let stars: Int
    let isNewBest: Bool

    static let countUpStart: TimeInterval = 0.35
    static let countUpDuration: TimeInterval = 1.1
    static let starGap: TimeInterval = 0.4

    func displayedScore(at elapsed: TimeInterval) -> Int {
        let progress = min(1, max(0, (elapsed - Self.countUpStart) / Self.countUpDuration))
        let eased = 1 - pow(1 - progress, 3)
        return Int((Double(finalScore) * eased).rounded(.down))
    }

    func starRevealTime(_ index: Int) -> TimeInterval {
        Self.countUpStart + Self.countUpDuration + 0.15 + Double(index) * Self.starGap
    }

    func revealedStars(at elapsed: TimeInterval) -> Int {
        (0..<stars).filter { elapsed >= starRevealTime($0) }.count
    }

    var ribbonTime: TimeInterval { starRevealTime(stars) + 0.05 }

    func showsRibbon(at elapsed: TimeInterval) -> Bool {
        isNewBest && elapsed >= ribbonTime
    }

    /// Coins start flying once the stars and ribbon have had their moment.
    var coinFlightStart: TimeInterval { ribbonTime + (isNewBest ? 0.35 : 0.1) }

    func totalDuration(coinFlight: CoinFlight) -> TimeInterval {
        max(ribbonTime + 0.3, coinFlight.endTime + 0.1)
    }
}

@MainActor
@Observable
final class ResultsViewModel {
    let summary: RoundSummary
    let thresholds: StarThresholds
    let timeline: ResultsTimeline
    let coinFlight: CoinFlight
    private(set) var openedAt: Date

    init(summary: RoundSummary, walletBefore: Int = 0, thresholds: StarThresholds = .standard, openedAt: Date = .now) {
        self.summary = summary
        self.thresholds = thresholds
        self.openedAt = openedAt
        let timeline = ResultsTimeline(
            finalScore: summary.finalScore,
            stars: thresholds.stars(for: summary.finalScore),
            isNewBest: summary.isNewBest
        )
        self.timeline = timeline
        self.coinFlight = CoinFlight(earned: summary.coinsEarned, walletBefore: walletBefore, start: timeline.coinFlightStart)
    }

    var totalDuration: TimeInterval { timeline.totalDuration(coinFlight: coinFlight) }

    func walletText(at elapsed: TimeInterval) -> String {
        HUDFormatting.score(coinFlight.displayedWallet(at: elapsed))
    }

    var title: String {
        switch summary.endReason {
        case .timeUp: String(localized: "TIME'S UP!")
        case .outOfHearts: String(localized: "OUT OF HEARTS!")
        case .bossDefeated: String(localized: "KING DOWN!")
        case .bossEscaped: String(localized: "THE KING ESCAPED!")
        }
    }

    var stars: Int { timeline.stars }

    /// The whole result in one sentence, read out by VoiceOver when the
    /// screen opens, since the reveal is all animation.
    var spokenSummary: String {
        var parts = [title.sentenceCased, String(localized: "Score \(HUDFormatting.score(summary.finalScore)).")]
        if timeline.isNewBest { parts.append(String(localized: "New best!")) }
        parts.append(String(localized: "\(stars) stars."))
        parts.append(String(localized: "Accuracy \(accuracyText), best combo \(bestComboText), \(summary.coinsEarned) coins earned."))
        return parts.joined(separator: " ")
    }
    var accuracyText: String { "\(summary.stats.accuracyPercent)%" }
    var bestComboText: String { "\(summary.stats.bestCombo)" }
    var perfectsText: String { "\(summary.stats.perfects)" }
    var coinsText: String { "+\(summary.coinsEarned)" }

    /// The score you'd need for the next star, or nil once you have all three.
    var nextStarTarget: Int? {
        [thresholds.one, thresholds.two, thresholds.three].first { summary.finalScore < $0 }
    }

    func elapsed(at date: Date) -> TimeInterval {
        date.timeIntervalSince(openedAt)
    }

    /// Jump straight to the end of the reveal, for an impatient tap.
    func skip(now: Date = .now) {
        guard elapsed(at: now) < totalDuration else { return }
        openedAt = now.addingTimeInterval(-totalDuration)
    }
}

extension ResultsViewModel {
    /// A strong round that set a new best, already fully revealed.
    static var preview: ResultsViewModel {
        var stats = RoundStats()
        stats.successfulTaps = 87
        stats.totalTaps = 94
        stats.molesHit = 81
        stats.bestCombo = 34
        stats.perfects = 12
        stats.goldenHits = 2
        stats.accuracyBonus = 920
        let summary = RoundSummary(finalScore: 24_650, previousBest: 19_200, stats: stats, endReason: .timeUp)
        return ResultsViewModel(summary: summary, walletBefore: 1_180, openedAt: .distantPast)
    }
}
