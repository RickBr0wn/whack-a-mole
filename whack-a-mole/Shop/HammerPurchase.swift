import Foundation

nonisolated enum PurchaseResult: Equatable, Sendable {
    case bought
    case alreadyOwned
    case notEnoughCoins(short: Int)
}

nonisolated extension Profile {
    func owns(_ hammer: HammerStyle) -> Bool {
        ownedHammers.contains(hammer.id)
    }

    var equippedStyle: HammerStyle {
        HammerCatalog.style(id: equippedHammer)
    }

    /// Takes the coins and adds the hammer, or explains why not. A new
    /// hammer is equipped straight away: that's why you bought it.
    mutating func buy(_ hammer: HammerStyle) -> PurchaseResult {
        guard !owns(hammer) else { return .alreadyOwned }
        guard coins >= hammer.price else { return .notEnoughCoins(short: hammer.price - coins) }
        coins -= hammer.price
        ownedHammers.insert(hammer.id)
        equippedHammer = hammer.id
        return .bought
    }

    /// Only a hammer you own can be equipped.
    @discardableResult
    mutating func equip(_ hammer: HammerStyle) -> Bool {
        guard owns(hammer) else { return false }
        equippedHammer = hammer.id
        return true
    }
}
