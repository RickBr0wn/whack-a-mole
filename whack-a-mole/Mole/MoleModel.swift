import Foundation

struct MoleModel: Identifiable, Hashable, Sendable {
    let id: UUID
    let position: GridPosition
    var isHit: Bool
    var isCracked: Bool
    let variant: MoleVariant
    let visibleDuration: TimeInterval

    var wearsHat: Bool { variant == .helmet }

    init(
        id: UUID = UUID(),
        position: GridPosition,
        isHit: Bool = false,
        isCracked: Bool = false,
        wearsHat: Bool = false,
        variant: MoleVariant = .plain,
        visibleDuration: TimeInterval = GameConstants.defaultMoleVisibleDuration
    ) {
        self.id = id
        self.position = position
        self.isHit = isHit
        self.isCracked = isCracked
        self.variant = wearsHat ? .helmet : variant
        self.visibleDuration = visibleDuration
    }
}
