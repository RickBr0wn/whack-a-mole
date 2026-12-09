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
        case .firstWhack: "First Whack"
        case .feverPitch: "Fever Pitch"
        case .halfCentury: "Half Century"
        case .perfectionist: "Perfectionist"
        case .sharpshooter: "Sharpshooter"
        case .untouchable: "Untouchable"
        case .moleMauler: "Mole Mauler"
        case .kingSlayer: "Regicide"
        case .starCollector: "Star Collector"
        case .survivor: "Survivor"
        case .regular: "Regular"
        case .hammerCollector: "Tool Shed"
        }
    }

    var detail: String {
        switch self {
        case .firstWhack: "Whack your first mole"
        case .feverPitch: "Reach Fever mode"
        case .halfCentury: "Hit a 50 combo"
        case .perfectionist: "10 Perfect hits in one round"
        case .sharpshooter: "100% accuracy over 30+ taps"
        case .untouchable: "Finish a timed round without losing a heart"
        case .moleMauler: "Whack 1,000 moles"
        case .kingSlayer: "Defeat the King Mole"
        case .starCollector: "3 stars on every Classic stage"
        case .survivor: "Score 40,000 in Endless"
        case .regular: "Play the Daily Challenge 7 days in a row"
        case .hammerCollector: "Own every hammer"
        }
    }
}
