import XCTest
@testable import whack_a_mole

final class HammerPurchaseTests: XCTestCase {

    private func profile(coins: Int) -> Profile {
        var profile = Profile()
        profile.coins = coins
        return profile
    }

    func test_buying_takesTheCoins_addsTheHammer_andEquipsIt() {
        var profile = profile(coins: 1_000)

        let result = profile.buy(.squeakyToy)

        XCTAssertEqual(result, .bought)
        XCTAssertEqual(profile.coins, 200)
        XCTAssertTrue(profile.owns(.squeakyToy))
        XCTAssertEqual(profile.equippedStyle, .squeakyToy)
    }

    func test_withoutEnoughCoins_nothingChanges_andTheShortfallIsGiven() {
        var profile = profile(coins: 500)
        let before = profile

        let result = profile.buy(.fryingPan)

        XCTAssertEqual(result, .notEnoughCoins(short: 700))
        XCTAssertEqual(profile, before)
    }

    func test_exactlyEnoughCoins_isEnough() {
        var profile = profile(coins: 800)

        XCTAssertEqual(profile.buy(.squeakyToy), .bought)
        XCTAssertEqual(profile.coins, 0)
    }

    func test_aHammerYouOwn_cantBeBoughtTwice() {
        var profile = profile(coins: 5_000)
        _ = profile.buy(.rubberChicken)
        let coins = profile.coins

        XCTAssertEqual(profile.buy(.rubberChicken), .alreadyOwned)
        XCTAssertEqual(profile.coins, coins)
        XCTAssertEqual(profile.buy(.wooden), .alreadyOwned)
    }

    func test_onlyOwnedHammers_canBeEquipped() {
        var profile = profile(coins: 0)

        XCTAssertFalse(profile.equip(.golden))
        XCTAssertEqual(profile.equippedStyle, .wooden)
        XCTAssertTrue(profile.equip(.wooden))
    }
}

@MainActor
final class ShopViewModelTests: XCTestCase {

    private func makeShop(coins: Int, owned: [HammerStyle] = [], equipped: HammerStyle = .wooden) -> (ShopViewModel, ProfileBox) {
        var profile = Profile()
        profile.coins = coins
        owned.forEach { profile.ownedHammers.insert($0.id) }
        profile.equippedHammer = equipped.id
        let box = ProfileBox(profile)
        let shop = ShopViewModel(profile: { box.profile }, onBuy: { box.profile.buy($0) }, onEquip: { box.profile.equip($0) })
        return (shop, box)
    }

    func test_opensOnTheEquippedHammer() {
        let (shop, _) = makeShop(coins: 0, owned: [.fryingPan], equipped: .fryingPan)

        XCTAssertEqual(shop.selected, .fryingPan)
        XCTAssertEqual(shop.actionTitle, "EQUIPPED")
        XCTAssertFalse(shop.isActionEnabled)
    }

    func test_shelfStates() {
        let (shop, _) = makeShop(coins: 1_000, owned: [.squeakyToy])

        XCTAssertEqual(shop.state(of: .wooden), .equipped)
        XCTAssertEqual(shop.state(of: .squeakyToy), .owned)
        XCTAssertEqual(shop.state(of: .fryingPan), .forSale(price: 1_200, affordable: false))
        XCTAssertEqual(shop.hammers.count, 5)
    }

    func test_buyingFromTheShop_updatesTheShelf_andCelebrates() {
        let (shop, box) = makeShop(coins: 2_000)
        shop.select(.fryingPan)
        XCTAssertEqual(shop.actionTitle, "BUY 1,200")

        shop.performAction()

        XCTAssertEqual(box.profile.coins, 800)
        XCTAssertEqual(shop.state(of: .fryingPan), .equipped)
        XCTAssertEqual(shop.purchaseCount, 1)
        XCTAssertEqual(shop.message, "FRYING PAN IS YOURS!")
    }

    func test_tooFewCoins_saysHowManyMore() {
        let (shop, box) = makeShop(coins: 100)
        shop.select(.golden)

        shop.performAction()

        XCTAssertEqual(shop.message, "2,900 MORE COINS NEEDED")
        XCTAssertEqual(shop.purchaseCount, 0)
        XCTAssertEqual(box.profile.coins, 100)
    }

    func test_equippingAnOwnedHammer() {
        let (shop, box) = makeShop(coins: 0, owned: [.rubberChicken])
        shop.select(.rubberChicken)
        XCTAssertEqual(shop.actionTitle, "EQUIP")

        shop.performAction()

        XCTAssertEqual(box.profile.equippedStyle, .rubberChicken)
        XCTAssertEqual(shop.state(of: .wooden), .owned)
    }

    func test_selectingAnotherHammer_clearsTheMessage() {
        let (shop, _) = makeShop(coins: 0)
        shop.select(.golden)
        shop.performAction()

        shop.select(.squeakyToy)

        XCTAssertNil(shop.message)
    }
}

@MainActor
final class ShopRouterTests: XCTestCase {

    func test_buyingInTheShop_spendsTheWallet_savesIt_andTheNextGameUsesIt() async throws {
        let (store, directory) = makeTemporaryProfileStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        await store.update { $0.coins = 1_000 }
        let router = AppRouter(
            loadingViewModel: LoadingViewModel(duration: 0.05, tickInterval: 0.01),
            audioManager: makeSilentAudioManager(),
            profileStore: store
        )
        await router.runLaunchSequence()

        router.showShop()
        XCTAssertEqual(router.screen, .shop)
        let shop = try XCTUnwrap(router.shopViewModel)
        shop.select(.squeakyToy)
        shop.performAction()

        XCTAssertEqual(router.wallet.coins, 200)
        router.closeShop()
        XCTAssertEqual(router.screen, .menu)
        XCTAssertNil(router.shopViewModel)
        router.startEndless()
        XCTAssertEqual(router.gameViewModel?.hammer, .squeakyToy)

        try await Task.sleep(for: .milliseconds(100))
        let saved = await store.load()
        XCTAssertEqual(saved.coins, 200)
        XCTAssertEqual(saved.equippedStyle, .squeakyToy)
    }
}
