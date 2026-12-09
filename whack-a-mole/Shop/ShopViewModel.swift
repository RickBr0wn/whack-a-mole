import Foundation
import Observation

/// One hammer's state on the shelf.
nonisolated enum ShopItemState: Equatable, Sendable {
    case equipped
    case owned
    case forSale(price: Int, affordable: Bool)
}

@Observable
@MainActor
final class ShopViewModel {
    private(set) var selected: HammerStyle
    private(set) var message: String?
    /// Bumped on each purchase so the view can celebrate it.
    private(set) var purchaseCount = 0

    private let profile: () -> Profile
    private let onBuy: (HammerStyle) -> PurchaseResult
    private let onEquip: (HammerStyle) -> Void

    init(
        profile: @escaping () -> Profile,
        onBuy: @escaping (HammerStyle) -> PurchaseResult,
        onEquip: @escaping (HammerStyle) -> Void
    ) {
        self.profile = profile
        self.onBuy = onBuy
        self.onEquip = onEquip
        self.selected = profile().equippedStyle
    }

    var hammers: [HammerStyle] { HammerCatalog.all }
    var coins: Int { profile().coins }

    func state(of hammer: HammerStyle) -> ShopItemState {
        let current = profile()
        if current.equippedStyle == hammer { return .equipped }
        if current.owns(hammer) { return .owned }
        return .forSale(price: hammer.price, affordable: current.coins >= hammer.price)
    }

    func select(_ hammer: HammerStyle) {
        selected = hammer
        message = nil
    }

    /// What the big button under the preview says.
    var actionTitle: String {
        switch state(of: selected) {
        case .equipped: String(localized: "EQUIPPED")
        case .owned: String(localized: "EQUIP")
        case .forSale(let price, _): String(localized: "BUY \(HUDFormatting.score(price))")
        }
    }

    var isActionEnabled: Bool { state(of: selected) != .equipped }

    func performAction() {
        switch state(of: selected) {
        case .equipped:
            return
        case .owned:
            onEquip(selected)
            message = nil
        case .forSale:
            switch onBuy(selected) {
            case .bought:
                purchaseCount += 1
                message = String(localized: "\(selected.name.uppercased()) IS YOURS!")
            case .alreadyOwned:
                message = nil
            case .notEnoughCoins(let short):
                message = String(localized: "\(HUDFormatting.score(short)) MORE COINS NEEDED")
            }
        }
    }
}

extension ShopViewModel {
    static var preview: ShopViewModel {
        var profile = Profile()
        profile.coins = 1_340
        profile.ownedHammers.insert(HammerStyle.squeakyToy.id)
        profile.equippedHammer = HammerStyle.squeakyToy.id
        let box = ProfileBox(profile)
        return ShopViewModel(
            profile: { box.profile },
            onBuy: { box.profile.buy($0) },
            onEquip: { box.profile.equip($0) }
        )
    }
}

/// Lets previews mutate a profile through the view model's closures.
@MainActor
final class ProfileBox {
    var profile: Profile
    init(_ profile: Profile) { self.profile = profile }
}
