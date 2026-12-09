import Foundation

/// The Daily Challenge's mix for the day: one rule change, picked from the
/// date, so each day plays a little differently and everyone gets the same one.
nonisolated enum DailyTwist: String, CaseIterable, Sendable {
    case goldRush
    case bombSquad
    case hardHats
    case iceAge
    case rushHour

    static func of(_ day: DailyDate) -> DailyTwist {
        allCases[Int(day.seed % UInt64(allCases.count))]
    }

    var title: String {
        switch self {
        case .goldRush: String(localized: "GOLD RUSH")
        case .bombSquad: String(localized: "BOMB SQUAD")
        case .hardHats: String(localized: "HARD HATS")
        case .iceAge: String(localized: "ICE AGE")
        case .rushHour: String(localized: "RUSH HOUR")
        }
    }

    var blurb: String {
        switch self {
        case .goldRush: String(localized: "Golden moles everywhere")
        case .bombSquad: String(localized: "Twice the bombs")
        case .hardHats: String(localized: "Helmets on every other mole")
        case .iceAge: String(localized: "Ice moles galore")
        case .rushHour: String(localized: "Moles pop up faster")
        }
    }

    var spawnIntervalScale: Double { self == .rushHour ? 0.8 : 1 }

    func apply(to weights: SpawnWeights) -> SpawnWeights {
        var weights = weights
        switch self {
        case .goldRush:
            weights.golden *= 4
            weights.bomb *= 0.7
        case .bombSquad:
            weights.bomb *= 2
        case .hardHats:
            weights.helmet *= 3
        case .iceAge:
            weights.ice *= 4
        case .rushHour:
            break
        }
        return weights
    }

    func apply(to table: SpawnTable) -> SpawnTable {
        SpawnTable(stages: table.stages.map {
            SpawnStage(fromLevel: $0.fromLevel, weights: apply(to: $0.weights), intervalScale: $0.intervalScale, visibleScale: $0.visibleScale)
        })
    }
}

nonisolated extension DailyDate {
    private static var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }

    var startOfDay: Date {
        Self.utc.date(from: DateComponents(year: year, month: month, day: day))!
    }

    func adding(days: Int) -> DailyDate {
        DailyDate(Self.utc.date(byAdding: .day, value: days, to: startOfDay)!)
    }
}
