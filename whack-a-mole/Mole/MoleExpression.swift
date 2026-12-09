import Foundation

nonisolated enum MoleExpression: CaseIterable, Sendable {
    case idle
    case surprised
    case hit
    case dazed
}

nonisolated enum MoleHeadgear: Equatable, Sendable {
    case none
    case hardHat
    case armyHelmet(dented: Bool)
}
