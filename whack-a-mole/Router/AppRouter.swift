import Foundation
import Observation

@Observable
@MainActor
final class AppRouter {
    typealias GameViewModelFactory = (ModeRules, ScoreViewModel, AudioManager, AppSettings, Wallet) -> GameViewModel

    private(set) var screen: AppScreen = .loading
    private(set) var menuViewModel: MenuViewModel?
    private(set) var gameViewModel: GameViewModel?
    private(set) var settingsViewModel: SettingsViewModel?
    private(set) var stageMapViewModel: StageMapViewModel?
    private(set) var shopViewModel: ShopViewModel?
    /// Newly unlocked achievements waiting to be announced, oldest first.
    private(set) var achievementToasts: [Achievement] = []
    private(set) var achievementsViewModel: AchievementsViewModel?

    let loadingViewModel: LoadingViewModel
    let audioManager: AudioManager
    let scoreViewModel: ScoreViewModel
    let profileStore: ProfileStore
    let settings = AppSettings()
    let wallet = Wallet()
    /// The profile as last loaded or saved.
    private(set) var profile = Profile()

    @ObservationIgnored
    private let makeGameViewModel: GameViewModelFactory
    @ObservationIgnored
    private let now: () -> Date
    @ObservationIgnored
    let gameCenter: GameCenterReporting

    /// The Daily Challenge's day, in UTC.
    var today: DailyDate { DailyDate(now()) }

    init(
        loadingViewModel: LoadingViewModel? = nil,
        audioManager: AudioManager? = nil,
        scoreViewModel: ScoreViewModel? = nil,
        profileStore: ProfileStore? = nil,
        makeGameViewModel: GameViewModelFactory? = nil,
        now: @escaping () -> Date = { .now },
        gameCenter: GameCenterReporting? = nil
    ) {
        self.now = now
        self.gameCenter = gameCenter ?? NoGameCenter()
        let store = profileStore ?? ProfileStore()
        self.profileStore = store
        self.loadingViewModel = loadingViewModel ?? LoadingViewModel()
        self.audioManager = audioManager ?? AudioManager(onMuteChange: { muted in
            await store.update { $0.settings.isMuted = muted }
        })
        self.scoreViewModel = scoreViewModel ?? ScoreViewModel()
        self.makeGameViewModel = makeGameViewModel ?? { rules, scoreViewModel, audioManager, settings, wallet in
            GameViewModel(rules: rules, scoreViewModel: scoreViewModel, audioManager: audioManager, settings: settings, wallet: wallet)
        }
    }

    /// Reads the profile while the loading bar fills, so it costs no extra time.
    func runLaunchSequence() async {
        guard screen == .loading else { return }
        gameCenter.authenticate { [weak self] in self?.syncGameCenter() }
        let store = profileStore
        async let loaded = store.load()
        await loadingViewModel.start()
        await restore(await loaded)
        finishLoading()
    }

    func restore(_ saved: Profile) async {
        profile = saved
        trackBest(for: .classic)
        await audioManager.restoreMuted(saved.settings.isMuted)
        settings.restore(saved.settings)
        wallet.restore(saved.coins)
        await audioManager.setVolumes(music: saved.settings.musicVolume, effects: saved.settings.effectsVolume)
        settings.onChange = { [weak self] values in self?.settingsChanged(values) }
    }

    /// Mute is owned by the menu's speaker button, so it's left out here to
    /// avoid writing back a stale value over it.
    private func settingsChanged(_ values: Profile.Settings) {
        let store = profileStore
        let audioManager = audioManager
        Task {
            await audioManager.setVolumes(music: values.musicVolume, effects: values.effectsVolume)
            await store.update {
                $0.settings.musicVolume = values.musicVolume
                $0.settings.effectsVolume = values.effectsVolume
                $0.settings.hapticsEnabled = values.hapticsEnabled
                $0.settings.reduceMotion = values.reduceMotion
            }
        }
    }

    func showSettings() {
        settingsViewModel = SettingsViewModel(settings: settings) { [weak self] in self?.resetProgress() }
    }

    func hideSettings() {
        settingsViewModel = nil
    }

    /// Wipes coins, stars, bests and stats but keeps the player's settings.
    func resetProgress() {
        scoreViewModel.resetHighScore()
        wallet.restore(0)
        let wipe: @Sendable (inout Profile) -> Void = { profile in
            let kept = profile.settings
            profile = Profile()
            profile.settings = kept
        }
        wipe(&profile)
        let store = profileStore
        Task { await store.update(wipe) }
    }

    func finishLoading() {
        guard screen == .loading else { return }
        menuViewModel = makeMenuViewModel()
        screen = .menu
    }

    private func makeMenuViewModel() -> MenuViewModel {
        MenuViewModel(
            audioManager: audioManager,
            wallet: wallet,
            isSoundOn: !profile.settings.isMuted,
            best: { [weak self] mode in self?.best(for: mode) ?? 0 },
            daily: { [weak self] in
                guard let self else { return DailyMenuInfo(day: DailyDate(.now), record: DailyRecord()) }
                return DailyMenuInfo(day: today, record: profile.daily)
            }
        )
    }

    /// Applied here at once, so the stage map is up to date the moment the
    /// player leaves the results, and saved in the background.
    private func recordRound(_ summary: RoundSummary, mode: GameMode, stage: Int?, thresholds: StarThresholds, day: DailyDate) {
        wallet.deposit(summary.coinsEarned)
        let record: @Sendable (inout Profile) -> Void = { profile in
            profile.recordRound(summary, mode: mode)
            if mode == .daily {
                profile.daily.record(summary.finalScore, on: day)
            }
            if let stage {
                profile.recordStageStars(thresholds.stars(for: summary.finalScore), stage: stage)
            }
        }
        record(&profile)
        let store = profileStore
        Task { await store.update(record) }
        announce(AchievementEvaluator.unlocked(by: summary, mode: mode, profile: profile, today: day))
        let gameCenter = gameCenter
        Task { await gameCenter.submit(score: summary.finalScore, mode: mode) }
    }

    /// Saves and queues newly earned achievements.
    private func announce(_ earned: [Achievement]) {
        guard !earned.isEmpty else { return }
        profile.unlock(earned)
        achievementToasts += earned
        let store = profileStore
        let gameCenter = gameCenter
        Task {
            await store.update { $0.unlock(earned) }
            await gameCenter.report(earned)
        }
    }

    /// Everything already earned, sent again: Game Center ignores repeats,
    /// and this covers anything unlocked while signed out.
    func syncGameCenter() {
        let unlocked = Achievement.allCases.filter(profile.hasUnlocked)
        let bests = [GameMode.endless, .daily].map { ($0, profile.best(for: $0)) }
        let gameCenter = gameCenter
        Task {
            await gameCenter.report(unlocked)
            for (mode, best) in bests {
                await gameCenter.submit(score: best, mode: mode)
            }
        }
    }

    func dismissAchievementToast() {
        guard !achievementToasts.isEmpty else { return }
        achievementToasts.removeFirst()
    }

    func showAchievements() {
        achievementsViewModel = AchievementsViewModel(profile: { [weak self] in self?.profile ?? Profile() })
        screen = .achievements
    }

    func closeAchievements() {
        achievementsViewModel = nil
        returnToMenu()
    }

    var equippedHammer: HammerStyle {
        HammerCatalog.style(id: profile.equippedHammer)
    }

    var stageProgress: StageProgress {
        StageProgress(stars: profile.stageStars)
    }

    func showShop() {
        shopViewModel = ShopViewModel(
            profile: { [weak self] in self?.profile ?? Profile() },
            onBuy: { [weak self] in self?.buyHammer($0) ?? .alreadyOwned },
            onEquip: { [weak self] in self?.equipHammer($0) }
        )
        screen = .shop
    }

    func closeShop() {
        shopViewModel = nil
        returnToMenu()
    }

    /// Applied locally first, so the coin chip drops the instant you buy, then saved.
    func buyHammer(_ hammer: HammerStyle) -> PurchaseResult {
        let result = profile.buy(hammer)
        guard result == .bought else { return result }
        wallet.restore(profile.coins)
        let store = profileStore
        Task { await store.update { _ = $0.buy(hammer) } }
        announce(AchievementEvaluator.unlocked(by: profile, today: today))
        return result
    }

    func equipHammer(_ hammer: HammerStyle) {
        guard profile.equip(hammer) else { return }
        let store = profileStore
        Task { await store.update { $0.equip(hammer) } }
    }

    func showStageMap() {
        gameViewModel?.stop()
        gameViewModel = nil
        stageMapViewModel = StageMapViewModel(progress: stageProgress)
        screen = .stageMap
    }

    /// Plays a Classic stage, if it's unlocked.
    func startStage(_ number: Int) {
        guard stageProgress.isUnlocked(number), let stage = StageCatalog.stage(number) else { return }
        start(stage.rules)
    }

    /// Starts the stage the map points at.
    func startGame() {
        startStage(stageProgress.currentStage)
    }

    func start(_ rules: ModeRules) {
        gameViewModel?.stop()
        trackBest(for: rules.mode)
        let viewModel = makeGameViewModel(rules, scoreViewModel, audioManager, settings, wallet)
        viewModel.hammer = equippedHammer
        let (mode, stage, thresholds, day) = (viewModel.mode, viewModel.stage, viewModel.thresholds, today)
        viewModel.onRoundEnded = { [weak self] summary in
            self?.recordRound(summary, mode: mode, stage: stage, thresholds: thresholds, day: day)
        }
        viewModel.start()
        show(viewModel)
    }

    func startEndless() {
        start(.endless)
    }

    /// Today's challenge, fixed for the whole UTC day even across midnight
    /// locally, so a retry is always the same round.
    func startDaily() {
        start(.daily(today))
    }

    /// Daily's HUD best is today's, since the round changes every day.
    func best(for mode: GameMode) -> Int {
        mode == .daily ? profile.daily.best(on: today) : profile.best(for: mode)
    }

    /// Each mode keeps its own best: the HUD shows, and a new best saves to,
    /// the mode being played.
    private func trackBest(for mode: GameMode) {
        scoreViewModel.setHighScore(best(for: mode))
        let store = profileStore
        scoreViewModel.onNewHighScore = { [weak self] best in
            self?.profile.recordBest(best, for: mode)
            Task { await store.update { $0.recordBest(best, for: mode) } }
        }
    }

    /// Leaving a Classic stage goes back to the map; anything else to the menu.
    func exitGame() {
        if gameViewModel?.stage != nil {
            showStageMap()
        } else {
            returnToMenu()
        }
    }

    func show(_ viewModel: GameViewModel) {
        gameViewModel = viewModel
        screen = .game
    }

    func returnToMenu() {
        gameViewModel?.stop()
        gameViewModel = nil
        stageMapViewModel = nil
        if menuViewModel == nil {
            menuViewModel = makeMenuViewModel()
        }
        screen = .menu
    }
}

#if DEBUG
extension AppRouter {
    /// Partway through Classic, shown on the map but never saved.
    func restoreDebugStageProgress() {
        profile.stageStars = StageMapViewModel.preview.progress.stars
    }

    func restoreDebugCoins(_ coins: Int) {
        profile.coins = coins
        wallet.restore(coins)
    }

    /// A few unlocked, one being announced; never saved.
    func restoreDebugAchievements() {
        profile.unlock([.firstWhack, .feverPitch, .kingSlayer, .untouchable, .regular])
        achievementToasts = [.halfCentury]
    }

    /// Some coins and one extra hammer, so every shelf state shows; never saved.
    func restoreDebugShop() {
        profile.coins = 1_340
        profile.ownedHammers.insert(HammerStyle.squeakyToy.id)
        profile.equippedHammer = HammerStyle.squeakyToy.id
        wallet.restore(profile.coins)
    }
}
#endif

extension AppRouter {
    static var preview: AppRouter {
        let router = AppRouter(loadingViewModel: .preview, scoreViewModel: .preview)
        router.finishLoading()
        return router
    }
}
