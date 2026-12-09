import Foundation

/// The Daily Challenge's memory: today's best, and how many days in a row
/// it's been played.
nonisolated struct DailyRecord: Codable, Equatable, Sendable {
    var lastPlayed: DailyDate?
    var bestOnLastPlayed = 0
    var streak = 0

    func best(on day: DailyDate) -> Int {
        lastPlayed == day ? bestOnLastPlayed : 0
    }

    /// A streak survives until a whole day is missed: playing yesterday
    /// keeps it alive today, waiting to be extended.
    func streak(on day: DailyDate) -> Int {
        guard let lastPlayed, lastPlayed == day || lastPlayed == day.adding(days: -1) else { return 0 }
        return streak
    }

    func hasPlayed(on day: DailyDate) -> Bool { lastPlayed == day }

    mutating func record(_ score: Int, on day: DailyDate) {
        if lastPlayed == day {
            bestOnLastPlayed = max(bestOnLastPlayed, score)
            return
        }
        streak = lastPlayed == day.adding(days: -1) ? streak + 1 : 1
        lastPlayed = day
        bestOnLastPlayed = score
    }
}
