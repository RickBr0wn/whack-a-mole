import Foundation
import Observation

/// Screen-level reactions to game events. Owns the screen shake; the board's
/// particles and pops are driven separately from `GameViewModel`.
@Observable
final class EffectsViewModel {
    private(set) var shake = ScreenShake()

    @ObservationIgnored
    private let now: () -> TimeInterval

    init(now: @escaping () -> TimeInterval = { Date.now.timeIntervalSinceReferenceDate }) {
        self.now = now
    }

    func handle(_ events: [GameEvent]) {
        for event in events {
            addTrauma(ShakeTrauma.amount(for: event))
        }
    }

    /// For impacts that aren't single game events, such as a boss's heavy hit.
    func addTrauma(_ amount: Double) {
        guard amount > 0 else { return }
        shake.add(amount, at: now())
    }

    func reset() {
        shake = ScreenShake()
    }
}

extension EffectsViewModel {
    static var preview: EffectsViewModel {
        let viewModel = EffectsViewModel()
        viewModel.addTrauma(ShakeTrauma.bomb)
        return viewModel
    }
}
