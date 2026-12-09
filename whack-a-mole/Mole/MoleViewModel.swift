import Foundation
import Observation

@Observable
final class MoleViewModel {
    private(set) var mole: MoleModel
    let idleMotion: MoleIdleMotion

    var isHit: Bool { mole.isHit }
    var isCracked: Bool { mole.isCracked }
    var wearsHat: Bool { mole.wearsHat }
    var position: GridPosition { mole.position }
    var visibleDuration: TimeInterval { mole.visibleDuration }

    var isIdleAnimating: Bool { !mole.isHit }

    var headgear: MoleHeadgear {
        Self.headgear(for: mole.variant, dented: mole.isCracked || mole.isHit)
    }

    nonisolated static func headgear(for variant: MoleVariant, dented: Bool = false) -> MoleHeadgear {
        switch variant {
        case .plain: .hardHat
        case .helmet: .armyHelmet(dented: dented)
        case .golden: .none
        case .ice: .snowCap
        }
    }

    var coat: MoleCoat { mole.variant.coat }

    /// Golden moles glitter while they're up for grabs.
    var hasSparkles: Bool { mole.variant == .golden && !mole.isHit }

    /// Ice moles puff frosty breath while they're up.
    var hasFrostBreath: Bool { mole.variant == .ice && !mole.isHit }

    var expression: MoleExpression {
        if mole.isHit { return .hit }
        if mole.isCracked { return .surprised }
        return .idle
    }

    init(mole: MoleModel) {
        self.mole = mole
        self.idleMotion = MoleIdleMotion(moleID: mole.id)
    }

    func markHit() {
        mole.isHit = true
    }

    func markCracked() {
        mole.isCracked = true
    }
}

extension MoleViewModel {
    static var preview: MoleViewModel {
        MoleViewModel(
            mole: MoleModel(position: GridPosition(column: 1, row: 1), visibleDuration: 1.5)
        )
    }
}
