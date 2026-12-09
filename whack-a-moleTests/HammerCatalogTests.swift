import XCTest
@testable import whack_a_mole

final class HammerCatalogTests: XCTestCase {

    func test_theStarter_isFree_andMatchesTheProfileDefault() {
        XCTAssertEqual(HammerCatalog.starter.price, 0)
        XCTAssertEqual(HammerCatalog.starter.id, Profile.starterHammer)
        XCTAssertTrue(Profile().ownedHammers.contains(HammerCatalog.starter.id))
    }

    func test_theCatalog_hasFiveHammers_inRisingPriceOrder() {
        let prices = HammerCatalog.all.map(\.price)

        XCTAssertEqual(HammerCatalog.all.count, 5)
        XCTAssertEqual(prices, prices.sorted())
        XCTAssertEqual(Set(HammerCatalog.all.map(\.id)).count, 5)
        XCTAssertEqual(Set(HammerCatalog.all.map(\.name)).count, 5)
    }

    func test_lookup_byId_fallsBackToTheStarter() {
        XCTAssertEqual(HammerCatalog.style(id: "fryingPan"), .fryingPan)
        XCTAssertEqual(HammerCatalog.style(id: "laserSword"), .wooden)
    }

    func test_eachHammer_hasItsOwnHitSound_andStarColours() {
        let sounds = HammerCatalog.all.map(\.hitCues)

        XCTAssertEqual(Set(sounds.map { $0[0] }).count, 4, "every hammer but the golden one has a new hit sound")
        XCTAssertEqual(HammerStyle.golden.hitCues, [.hit, .coinClink])
        for style in HammerCatalog.all {
            XCTAssertFalse(style.starPalette.isEmpty)
            for cue in style.hitCues {
                XCTAssertFalse(SoundBank.notes(for: cue).isEmpty, "\(style) \(cue)")
            }
        }
    }

    func test_hits_soundLikeTheEquippedHammer_andTheComboPitchesIt() {
        let spot = GridPosition(column: 0, row: 0)
        let events: [GameEvent] = [.hit(id: UUID(), kind: .mole, position: spot, points: 100), .comboChanged(from: 9, to: 10)]

        let requests = AudioDirector.requests(for: events, hammer: .fryingPan)

        XCTAssertEqual(requests.map(\.cue), [.panClang])
        XCTAssertEqual(requests[0].pitch, AudioDirector.comboPitch(10))
        XCTAssertGreaterThan(requests[0].pitch, 1)
    }

    func test_specialMoles_keepTheirExtraSound_withAnyHammer() {
        let event = GameEvent.hit(id: UUID(), kind: .goldenMole, position: GridPosition(column: 0, row: 0), points: 500)

        XCTAssertEqual(AudioDirector.cues(for: event, hammer: .squeakyToy), [.toySqueak, .goldenChime])
        XCTAssertEqual(AudioDirector.cues(for: event), [.hit, .goldenChime])
    }

    func test_newHitSounds_varyInPitch_likeTheOtherPercussion() {
        XCTAssertTrue(SoundCue.toySqueak.variesPitch)
        XCTAssertTrue(SoundCue.panClang.variesPitch)
        XCTAssertTrue(SoundCue.chickenSquawk.variesPitch)
    }

    @MainActor
    func test_theRouter_hands_theEquippedHammer_toEachGame() async {
        let (store, directory) = makeTemporaryProfileStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        await store.update {
            $0.ownedHammers.insert("rubberChicken")
            $0.equippedHammer = "rubberChicken"
        }
        let router = AppRouter(
            loadingViewModel: LoadingViewModel(duration: 0.05, tickInterval: 0.01),
            audioManager: makeSilentAudioManager(),
            profileStore: store
        )
        await router.runLaunchSequence()

        router.startEndless()

        XCTAssertEqual(router.gameViewModel?.hammer, .rubberChicken)
    }
}
