import XCTest
@testable import whack_a_mole

final class ProfileTests: XCTestCase {

    func test_newProfile_startsWithTheWoodenHammer_andNothingElse() {
        let profile = Profile()

        XCTAssertEqual(profile.coins, 0)
        XCTAssertEqual(profile.ownedHammers, [Profile.starterHammer])
        XCTAssertEqual(profile.equippedHammer, Profile.starterHammer)
        XCTAssertEqual(profile.best(for: .classic), 0)
    }

    func test_recordBest_onlyEverRaisesIt() {
        var profile = Profile()

        profile.recordBest(500, for: .classic)
        profile.recordBest(200, for: .classic)

        XCTAssertEqual(profile.best(for: .classic), 500)
        XCTAssertEqual(profile.best(for: .endless), 0)
    }

    func test_recordRound_addsUpLifetimeStats() {
        var profile = Profile()
        var stats = RoundStats()
        stats.molesHit = 20
        stats.goldenHits = 2
        stats.perfects = 5
        stats.bestCombo = 12
        let summary = RoundSummary(finalScore: 9_000, previousBest: 0, stats: stats, endReason: .timeUp)

        profile.recordRound(summary, mode: .classic)
        profile.recordRound(summary, mode: .classic)

        XCTAssertEqual(profile.stats.roundsPlayed, 2)
        XCTAssertEqual(profile.stats.molesWhacked, 40)
        XCTAssertEqual(profile.stats.goldenMolesHit, 4)
        XCTAssertEqual(profile.stats.perfects, 10)
        XCTAssertEqual(profile.stats.bestCombo, 12)
        XCTAssertEqual(profile.best(for: .classic), 9_000)
    }

    func test_encodeThenDecode_roundTrips() throws {
        var profile = Profile()
        profile.coins = 321
        profile.recordBest(4_000, for: .daily)
        profile.stageStars = [1: 3, 2: 1]
        profile.settings.musicVolume = 0.4
        profile.achievements = ["firstGolden"]

        let decoded = try JSONDecoder().decode(Profile.self, from: JSONEncoder().encode(profile))

        XCTAssertEqual(decoded, profile)
    }

    func test_anOlderSaveMissingFields_decodesWithDefaults() throws {
        let json = #"{"version": 1, "coins": 50, "settings": {"isMuted": true}}"#

        let decoded = try JSONDecoder().decode(Profile.self, from: Data(json.utf8))

        XCTAssertEqual(decoded.coins, 50)
        XCTAssertTrue(decoded.settings.isMuted)
        XCTAssertEqual(decoded.settings.musicVolume, 1)
        XCTAssertEqual(decoded.ownedHammers, [Profile.starterHammer])
        XCTAssertEqual(decoded.stats, Profile.Stats())
    }

    func test_bestScores_areSavedAsReadableKeys() throws {
        var profile = Profile()
        profile.recordBest(1_200, for: .classic)

        let json = String(decoding: try JSONEncoder().encode(profile), as: UTF8.self)

        XCTAssertTrue(json.contains(#""classic":1200"#), json)
    }
}

final class ProfileStoreTests: XCTestCase {

    private var directories: [URL] = []

    override func tearDown() {
        directories.forEach { try? FileManager.default.removeItem(at: $0) }
        directories = []
        super.tearDown()
    }

    private func makeStore(legacy: UserDefaults = makeIsolatedUserDefaults()) -> ProfileStore {
        let (store, directory) = makeTemporaryProfileStore(legacyDefaults: legacy)
        directories.append(directory)
        return store
    }

    func test_firstLaunch_migratesTheOldHighScoreAndMuteFlag() async {
        let legacy = makeIsolatedUserDefaults()
        legacy.set(4_100, forKey: ProfileStore.legacyHighScoreKey)
        legacy.set(true, forKey: ProfileStore.legacyMutedKey)
        let store = makeStore(legacy: legacy)

        let profile = await store.load()

        XCTAssertEqual(profile.best(for: .classic), 4_100)
        XCTAssertTrue(profile.settings.isMuted)
    }

    func test_firstLaunch_withNothingToMigrate_startsFresh() async {
        let profile = await makeStore().load()

        XCTAssertEqual(profile, Profile())
    }

    func test_migration_writesTheFile_soItOnlyHappensOnce() async {
        let legacy = makeIsolatedUserDefaults()
        legacy.set(800, forKey: ProfileStore.legacyHighScoreKey)
        let (store, directory) = makeTemporaryProfileStore(legacyDefaults: legacy)
        directories.append(directory)
        _ = await store.load()
        legacy.set(99_999, forKey: ProfileStore.legacyHighScoreKey)

        let reopened = await ProfileStore(directory: directory, legacyDefaults: legacy).load()

        XCTAssertEqual(reopened.best(for: .classic), 800)
    }

    func test_update_isSaved_andSurvivesAReopen() async throws {
        let (store, directory) = makeTemporaryProfileStore()
        directories.append(directory)

        await store.update { $0.coins = 77 }
        let reopened = await ProfileStore(directory: directory, legacyDefaults: makeIsolatedUserDefaults()).load()

        XCTAssertEqual(reopened.coins, 77)
        let fileURL = await store.fileURL
        XCTAssertTrue(FileManager.default.fileExists(atPath: fileURL.path()))
    }

    func test_aCorruptFile_isMovedAside_andThePlayerKeepsTheirLegacyBest() async throws {
        let legacy = makeIsolatedUserDefaults()
        legacy.set(2_500, forKey: ProfileStore.legacyHighScoreKey)
        let (store, directory) = makeTemporaryProfileStore(legacyDefaults: legacy)
        directories.append(directory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("not json {".utf8).write(to: directory.appending(path: ProfileStore.fileName))

        let profile = await store.load()

        XCTAssertEqual(profile.best(for: .classic), 2_500)
        let files = try FileManager.default.contentsOfDirectory(atPath: directory.path())
        XCTAssertTrue(files.contains { $0.hasPrefix("profile.corrupt-") }, "\(files)")
    }

    func test_aSaveFromANewerVersion_isReadButNeverOverwritten() async throws {
        let (store, directory) = makeTemporaryProfileStore()
        directories.append(directory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let future = #"{"version": 99, "coins": 5000}"#
        let fileURL = directory.appending(path: ProfileStore.fileName)
        try Data(future.utf8).write(to: fileURL)

        let profile = await store.load()
        await store.update { $0.coins = 1 }

        XCTAssertEqual(profile.coins, 5_000)
        let isReadOnly = await store.isReadOnly
        XCTAssertTrue(isReadOnly)
        XCTAssertEqual(String(decoding: try Data(contentsOf: fileURL), as: UTF8.self), future)
    }
}

@MainActor
final class RouterProfileTests: XCTestCase {

    private func makeRouter(store: ProfileStore) -> AppRouter {
        AppRouter(
            loadingViewModel: LoadingViewModel(duration: 0.05, tickInterval: 0.01),
            audioManager: makeSilentAudioManager(),
            scoreViewModel: ScoreViewModel(),
            profileStore: store,
            makeGameViewModel: { _, scoreViewModel, audioManager, _, _ in
                GameViewModel(
                    scoreViewModel: scoreViewModel,
                    audioManager: audioManager,
                    configuration: GameEngine.Configuration(spawnInterval: 1_000, perfectWindow: 0, roundDuration: 1, accuracyBonusPerPercent: 0),
                    loop: GameLoop(clock: ManualFrameClock())
                )
            }
        )
    }

    func test_launch_restoresTheSavedBest_andSoundSetting() async {
        let (store, directory) = makeTemporaryProfileStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        await store.update {
            $0.recordBest(6_000, for: .classic)
            $0.settings.isMuted = true
        }
        let router = makeRouter(store: store)

        await router.runLaunchSequence()

        XCTAssertEqual(router.scoreViewModel.highScore, 6_000)
        XCTAssertEqual(router.menuViewModel?.isSoundOn, false)
    }

    func test_aFinishedRound_isRecordedInTheProfile() async throws {
        let (store, directory) = makeTemporaryProfileStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        let router = makeRouter(store: store)
        await router.runLaunchSequence()
        router.startGame()
        let game = try XCTUnwrap(router.gameViewModel)
        let spot = GridPosition(column: 1, row: 1)
        game.spawnMole(at: spot)
        game.handleTap(at: spot)

        game.advance(by: 2)

        for _ in 0..<50 where await store.load().stats.roundsPlayed == 0 {
            try await Task.sleep(for: .milliseconds(10))
        }
        let profile = await store.load()
        XCTAssertEqual(profile.stats.roundsPlayed, 1)
        XCTAssertEqual(profile.stats.molesWhacked, 1)
        XCTAssertGreaterThanOrEqual(profile.best(for: .classic), GameConstants.basePointsPerHit)
        game.stop()
    }

    func test_aNewBestMidRound_isSavedStraightAway() async throws {
        let (store, directory) = makeTemporaryProfileStore()
        defer { try? FileManager.default.removeItem(at: directory) }
        let router = makeRouter(store: store)
        await router.runLaunchSequence()
        router.startGame()
        let game = try XCTUnwrap(router.gameViewModel)
        let spot = GridPosition(column: 1, row: 1)
        game.spawnMole(at: spot)

        game.handleTap(at: spot)

        for _ in 0..<50 where await store.load().best(for: .classic) == 0 {
            try await Task.sleep(for: .milliseconds(10))
        }
        let best = await store.load().best(for: .classic)
        XCTAssertEqual(best, GameConstants.basePointsPerHit)
        game.stop()
    }
}
