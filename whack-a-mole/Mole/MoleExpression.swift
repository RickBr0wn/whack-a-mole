import Foundation

nonisolated enum MoleExpression: CaseIterable, Sendable {
    case idle
    case surprised
    case hit
    case dazed
}

nonisolated enum MoleHeadgear: CaseIterable, Sendable {
    case none
    case hardHat
}
