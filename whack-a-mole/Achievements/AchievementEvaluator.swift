import Foundation

/// Decides which achievements are newly earned. Pure functions of a finished
/// round and the profile it was recorded into, so every rule is testable
/// without playing.
nonisolated enum AchievementEvaluator {
    static let halfCenturyCombo = 50
    static let perfectionistPerfects = 10
    static let sharpshooterTaps = 30
    static let moleMaulerMoles = 1_000
    static let survivorScore = 40_000
    static let regularStreak = 7

    /// Everything earned by this round, given the profile *after* recording
    /// it, that isn't already unlocked.
    static func unlocked(by summary: RoundSummary, mode: GameMode, profile: Profile, today: DailyDate) -> [Achievement] {
        let stats = summary.stats
        var earned: [Achievement] = []
        if stats.molesHit > 0 { earned.append(.firstWhack) }
        if stats.fevers > 0 { earned.append(.feverPitch) }
        if stats.bestCombo >= halfCenturyCombo { earned.append(.halfCentury) }
        if stats.perfects >= perfectionistPerfects { earned.append(.perfectionist) }
        if stats.totalTaps >= sharpshooterTaps, stats.successfulTaps == stats.totalTaps { earned.append(.sharpshooter) }
        if mode != .endless, summary.endReason != .outOfHearts, stats.heartsLost == 0, stats.molesHit > 0 { earned.append(.untouchable) }
        if stats.bossDefeated { earned.append(.kingSlayer) }
        if mode == .endless, summary.finalScore >= survivorScore { earned.append(.survivor) }
        earned += unlocked(by: profile, today: today)
        return fresh(earned, for: profile)
    }

    /// The ones that depend only on what's saved, so they can also be
    /// earned outside a round (buying the last hammer in the shop).
    static func unlocked(by profile: Profile, today: DailyDate) -> [Achievement] {
        var earned: [Achievement] = []
        if profile.stats.molesWhacked >= moleMaulerMoles { earned.append(.moleMauler) }
        if StageCatalog.stages.allSatisfy({ (profile.stageStars[$0.number] ?? 0) >= 3 }) { earned.append(.starCollector) }
        if profile.daily.streak(on: today) >= regularStreak { earned.append(.regular) }
        if HammerCatalog.all.allSatisfy(profile.owns) { earned.append(.hammerCollector) }
        return fresh(earned, for: profile)
    }

    private static func fresh(_ earned: [Achievement], for profile: Profile) -> [Achievement] {
        var seen: Set<Achievement> = []
        return earned.filter { !profile.achievements.contains($0.id) && seen.insert($0).inserted }
    }
}

nonisolated extension Profile {
    func hasUnlocked(_ achievement: Achievement) -> Bool {
        achievements.contains(achievement.id)
    }

    mutating func unlock(_ earned: [Achievement]) {
        achievements.formUnion(earned.map(\.id))
    }
}
