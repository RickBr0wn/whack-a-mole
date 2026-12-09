import Foundation

/// The boss at the end of Classic stages 5 and 10: one big mole that takes
/// many hits and hops to a new hole each time it's struck.
nonisolated struct KingMoleModel: Equatable, Sendable {
    /// One fixed identity, so taps planned against the boss survive its hops.
    static let id = UUID(uuidString: "4B1A6000-0000-4000-8000-00000000B055")!

    var position: GridPosition
    var hitsRemaining: Int
    let maxHits: Int
    var timeUntilHop: TimeInterval

    var health: Double {
        maxHits > 0 ? Double(hitsRemaining) / Double(maxHits) : 0
    }
}
