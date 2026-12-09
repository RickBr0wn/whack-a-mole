import Foundation
import Observation

/// The player's coin balance, shared by every screen that shows it.
@Observable
@MainActor
final class Wallet {
    private(set) var coins: Int

    init(coins: Int = 0) {
        self.coins = max(0, coins)
    }

    func deposit(_ amount: Int) {
        coins += max(0, amount)
    }

    func restore(_ saved: Int) {
        coins = max(0, saved)
    }
}
