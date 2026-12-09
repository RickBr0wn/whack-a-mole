import Foundation

/// What the menu's Daily Challenge ticket shows.
nonisolated struct DailyMenuInfo: Equatable, Sendable {
    let twist: DailyTwist
    let streak: Int
    let hasPlayedToday: Bool

    init(day: DailyDate, record: DailyRecord) {
        twist = DailyTwist.of(day)
        streak = record.streak(on: day)
        hasPlayedToday = record.hasPlayed(on: day)
    }

    /// "3 DAY STREAK", or a nudge to start one.
    var streakText: String {
        switch streak {
        case 0: String(localized: "START A STREAK!")
        default: String(localized: "\(streak) DAY STREAK")
        }
    }
}
