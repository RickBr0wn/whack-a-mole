import Foundation

/// The twelve things worth bragging about. Ids are saved in the profile and
/// will be Game Center ids later, so they never change once shipped.
nonisolated enum Achievement: String, CaseIterable, Identifiable, Sendable {
    case firstWhack
    case feverPitch
    case halfCentury
    case perfectionist
    case sharpshooter
    case untouchable
    case moleMauler
    case kingSlayer
    case starCollector
    case survivor
    case regular
    case hammerCollector

    var id: String { rawValue }

    var title: String {
        switch self {
        case .firstWhack: String(localized: "First Whack")
        case .feverPitch: String(localized: "Fever Pitch")
        case .halfCentury: String(localized: "Half Century")
        case .perfectionist: String(localized: "Perfectionist")
        case .sharpshooter: String(localized: "Sharpshooter")
        case .untouchable: String(localized: "Untouchable")
        case .moleMauler: String(localized: "Mole Mauler")
        case .kingSlayer: String(localized: "Regicide")
        case .starCollector: String(localized: "Star Collector")
        case .survivor: String(localized: "Survivor")
        case .regular: String(localized: "Regular")
        case .hammerCollector: String(localized: "Tool Shed")
        }
    }

    var detail: String {
        switch self {
        case .firstWhack: String(localized: "Whack your first mole")
        case .feverPitch: String(localized: "Reach Fever mode")
        case .halfCentury: String(localized: "Hit a 50 combo")
        case .perfectionist: String(localized: "10 Perfect hits in one round")
        case .sharpshooter: String(localized: "Flawless accuracy over 30+ taps")
        case .untouchable: String(localized: "Finish a timed round without losing a heart")
        case .moleMauler: String(localized: "Whack 1,000 moles")
        case .kingSlayer: String(localized: "Defeat the King Mole")
        case .starCollector: String(localized: "3 stars on every Classic stage")
        case .survivor: String(localized: "Score 40,000 in Endless")
        case .regular: String(localized: "Play the Daily Challenge 7 days in a row")
        case .hammerCollector: String(localized: "Own every hammer")
        }
    }
}
