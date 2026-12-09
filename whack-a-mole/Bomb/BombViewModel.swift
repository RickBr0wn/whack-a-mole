import Foundation
import Observation

@Observable
final class BombViewModel {
    private(set) var bomb: BombModel

    var isExploded: Bool { bomb.isExploded }
    var position: GridPosition { bomb.position }
    var visibleDuration: TimeInterval { bomb.visibleDuration }
    var riseDuration: TimeInterval { GameConstants.bombRiseDuration }
    var expression: BombExpression { bomb.isExploded ? .exploded : .menacing }

    init(bomb: BombModel) {
        self.bomb = bomb
    }

    func explode() {
        bomb.isExploded = true
    }
}

extension BombViewModel {
    static var preview: BombViewModel {
        BombViewModel(
            bomb: BombModel(position: GridPosition(column: 1, row: 1), visibleDuration: 2.0)
        )
    }
}
