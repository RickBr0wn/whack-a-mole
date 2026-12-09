import Foundation
import Observation

@Observable
@MainActor
final class GameViewModel {
    private(set) var engine: GameEngine
    let scoreViewModel: ScoreViewModel
    let effects: EffectsViewModel
    private(set) var lastPop: ComicPop?
    private(set) var lastStrike: HammerStrike?
    private(set) var effectLog = BoardEffectLog()

    @ObservationIgnored
    private let loop: GameLoop

    @ObservationIgnored
    private var comicPops = ComicPopDirector()

    @ObservationIgnored
    private let listeners: [any GameEventListener]

    @ObservationIgnored
    private var autoplay: AutoplayBot?

    @ObservationIgnored
    private var moleViewModels: [UUID: MoleViewModel] = [:]

    @ObservationIgnored
    private var bombViewModels: [UUID: BombViewModel] = [:]

    var state: GameState { engine.state }
    var moles: [MoleModel] { engine.moles }
    var bombs: [BombModel] { engine.bombs }
    var elapsedTime: TimeInterval { engine.elapsedTime }
    var hearts: Int { engine.hearts }
    var roundSummary: RoundSummary { engine.roundSummary }
    var fever: FeverDisplay {
        FeverDisplay(remaining: engine.feverRemaining, duration: GameConstants.feverDuration)
    }
    var timerDisplay: RoundTimerDisplay {
        RoundTimerDisplay(
            timeRemaining: engine.bossTimeRemaining ?? engine.roundTimeRemaining,
            elapsed: engine.elapsedTime,
            freezeRemaining: engine.roundFreezeRemaining
        )
    }
    var level: Int { engine.level }
    var boss: KingMoleModel? { engine.boss }

    /// The latest thing for VoiceOver to call out, such as "Golden mole, top left".
    private(set) var spokenHint: SpokenHint?

    func accessibilityLabel(at position: GridPosition) -> String {
        HoleAccessibility.label(for: occupant(at: position), at: position, columns: gridColumns, rows: gridRows)
    }

    private func occupant(at position: GridPosition) -> HoleAccessibility.Occupant {
        if let boss, boss.position == position { return .king(hitsRemaining: boss.hitsRemaining) }
        if bombs.contains(where: { $0.position == position }) { return .bomb }
        if let mole = moles.first(where: { $0.position == position }) {
            return .mole(mole.variant, isCracked: mole.isCracked, isHit: mole.isHit)
        }
        return .empty
    }
    /// The equipped hammer: how swings look and hits sound and sparkle.
    var hammer: HammerStyle = .wooden {
        didSet { listeners.compactMap { $0 as? AudioDirector }.forEach { $0.hammer = hammer } }
    }
    var escapeMeter: EscapeMeter? {
        engine.configuration.escapesPerHeart.map { EscapeMeter(penalisedEscapes: engine.penalisedEscapes, perHeart: $0) }
    }
    var gridColumns: Int { engine.configuration.gridColumns }
    var gridRows: Int { engine.configuration.gridRows }
    var difficulty: DifficultyModel { engine.difficulty }

    init(
        scoreViewModel: ScoreViewModel,
        audioManager: AudioManager,
        configuration: GameEngine.Configuration = .standard,
        generator: SeededGenerator = .randomlySeeded(),
        loop: GameLoop? = nil,
        additionalListeners: [any GameEventListener] = [],
        autoplay: AutoplayBot? = nil,
        effects: EffectsViewModel? = nil,
        hapticPlayer: HapticPlaying? = nil,
        countdown: RoundCountdown = .none,
        musicPlayer: MusicPlaying? = nil,
        settings: AppSettings? = nil,
        wallet: Wallet? = nil,
        mode: GameMode = .classic,
        thresholds: StarThresholds = .standard,
        stage: Int? = nil
    ) {
        self.mode = mode
        self.thresholds = thresholds
        self.stage = stage
        self.wallet = wallet ?? Wallet()
        let settings = settings ?? AppSettings()
        self.settings = settings
        self.countdown = countdown
        self.musicPlayer = musicPlayer ?? audioManager
        self.autoplay = autoplay
        self.scoreViewModel = scoreViewModel
        self.effects = effects ?? EffectsViewModel()
        self.loop = loop ?? GameLoop()
        self.listeners = [
            AudioDirector(player: audioManager),
            HapticsDirector(player: hapticPlayer ?? SystemHapticPlayer(), isEnabled: { settings.hapticsEnabled }),
        ] + additionalListeners
        self.engine = GameEngine(configuration: configuration, generator: generator, highScore: scoreViewModel.highScore)
    }

    /// A paused round keeps its state but ignores taps and stops the clock.
    private(set) var isPaused = false
    let countdown: RoundCountdown
    let settings: AppSettings
    let wallet: Wallet
    let mode: GameMode
    let thresholds: StarThresholds
    let stage: Int?
    /// Called once per finished round, so the profile can record it.
    @ObservationIgnored
    var onRoundEnded: ((RoundSummary) -> Void)?
    private let musicPlayer: MusicPlaying
    private var playingMusic: MusicState?

    /// The band plays from the countdown on, goes quiet while paused or once
    /// the round is over, adds its Fever layer, and speeds up at the end.
    var musicState: MusicState {
        guard state == .playing, !isPaused else { return .silent }
        let hurry = engine.roundTimeRemaining.map { $0 <= GameConstants.urgentTimeRemaining } ?? false
        return MusicState(song: .game, fever: engine.isFeverActive, hurry: hurry)
    }

    private func syncMusic() {
        let target = musicState
        guard target != playingMusic else { return }
        playingMusic = target
        let player = musicPlayer
        Task { await player.setMusic(target) }
    }
    /// Time into the pre-round countdown; nil once it has finished.
    private(set) var countdownElapsed: TimeInterval?

    var countdownBeat: CountdownBeat? { countdownElapsed.flatMap(countdown.beat(at:)) }
    var countdownProgress: Double { countdownElapsed.map(countdown.beatProgress(at:)) ?? 1 }
    var isCountingDown: Bool { countdownElapsed.map(countdown.holdsEngine(at:)) ?? false }
    /// Set when a round ends; cleared when the next one starts.
    private(set) var results: ResultsViewModel?

    #if DEBUG
    func showResults(_ results: ResultsViewModel) {
        self.results = results
    }

    /// Plays out the countdown and the whole round in one go, landing on the boss.
    func skipToBoss() {
        advance(by: countdown.totalDuration + (engine.roundTimeRemaining ?? 0) + 0.01)
    }
    #endif

    func pause() {
        guard state == .playing, !isPaused else { return }
        isPaused = true
        loop.pause()
        syncMusic()
    }

    func resume() {
        guard isPaused else { return }
        isPaused = false
        loop.resume()
        syncMusic()
    }

    func start() {
        guard state != .playing else { return }
        isPaused = false
        results = nil
        countdownElapsed = countdown.totalDuration > 0 ? 0 : nil
        clearOccupantViewModels()
        engine.start()
        scoreViewModel.apply(engine.score)
        loop.start { [weak self] delta in
            self?.advance(by: delta)
        }
        syncMusic()
    }

    func stop() {
        isPaused = false
        countdownElapsed = nil
        loop.stop()
        engine.stop()
        clearOccupantViewModels()
        syncMusic()
    }

    func restart() {
        stop()
        start()
    }

    var isAutoplaying: Bool { autoplay != nil }

    func advance(by seconds: TimeInterval) {
        let playTime = consumeCountdown(seconds)
        guard playTime > 0 else { return }
        handle(engine.advance(by: playTime))
        syncMusic()
        performAutoplayTaps()
    }

    /// Runs the countdown forward and returns how much of `seconds` is left
    /// over for the engine once its hold is released.
    private func consumeCountdown(_ seconds: TimeInterval) -> TimeInterval {
        guard let elapsed = countdownElapsed else { return seconds }
        let held = min(seconds, max(0, countdown.holdDuration - elapsed))
        let next = elapsed + seconds
        countdownElapsed = next >= countdown.totalDuration ? nil : next
        return seconds - held
    }

    private func performAutoplayTaps() {
        guard var bot = autoplay else { return }
        let due = bot.dueTaps(at: engine.elapsedTime)
        autoplay = bot
        for tap in due {
            if tap.occupantID == KingMoleModel.id {
                guard engine.boss?.position == tap.position else { continue }
            } else {
                guard let mole = engine.moles.first(where: { $0.id == tap.occupantID }), !mole.isHit else { continue }
            }
            handleTap(at: tap.position)
        }
    }

    func handleTap(at position: GridPosition, touch: CGPoint? = nil) {
        guard !isPaused, !isCountingDown else { return }
        if engine.state == .playing {
            lastStrike = HammerStrike(position: position, touch: touch)
        }
        handle(engine.tap(at: position))
    }

    func spawnMole(at position: GridPosition, wearsHat: Bool = false) {
        handle(engine.spawnMole(at: position, wearsHat: wearsHat))
    }

    func spawnMole(at position: GridPosition, variant: MoleVariant) {
        handle(engine.spawnMole(at: position, variant: variant))
    }

    func spawnBomb(at position: GridPosition) {
        handle(engine.spawnBomb(at: position))
    }

    func moleViewModel(for mole: MoleModel) -> MoleViewModel {
        moleViewModels[mole.id] ?? MoleViewModel(mole: mole)
    }

    func bombViewModel(for bomb: BombModel) -> BombViewModel {
        bombViewModels[bomb.id] ?? BombViewModel(bomb: bomb)
    }

    private func handle(_ events: [GameEvent]) {
        guard !events.isEmpty else { return }
        scoreViewModel.apply(engine.score)
        effectLog.record(events, reducingMotion: settings.reducesMotion)
        if !settings.reducesMotion {
            effects.handle(events)
        }
        for event in events {
            if let pop = comicPops.pop(for: event) {
                lastPop = pop
            }
            if let hint = HoleAccessibility.hint(for: event, columns: gridColumns, rows: gridRows) {
                spokenHint = SpokenHint(text: hint)
            }
        }

        for event in events {
            switch event {
            case .spawned(let id, let kind, _):
                registerViewModel(for: id, kind: kind)
            case .cracked(let id, _):
                moleViewModels[id]?.markCracked()
            case .hit(let id, _, _, _):
                moleViewModels[id]?.markHit()
            case .bombHit(let id, _):
                bombViewModels[id]?.explode()
            case .roundEnded:
                loop.stop()
                let summary = engine.roundSummary
                results = ResultsViewModel(summary: summary, walletBefore: wallet.coins, thresholds: thresholds)
                onRoundEnded?(summary)
            case .escaped, .emptyTap, .comboChanged, .levelUp, .heartLost, .feverStarted, .feverEnded, .perfect,
                 .bossAppeared, .bossHit, .bossHopped, .bossDefeated, .bossEscaped:
                break
            }
        }

        pruneOccupantViewModels()
        autoplay?.observe(events, at: engine.elapsedTime)
        listeners.forEach { $0.handle(events) }
    }

    private func registerViewModel(for id: UUID, kind: OccupantKind) {
        switch kind {
        case .mole, .hatMole, .goldenMole, .iceMole:
            if let mole = engine.moles.first(where: { $0.id == id }) {
                moleViewModels[id] = MoleViewModel(mole: mole)
            }
        case .bomb:
            if let bomb = engine.bombs.first(where: { $0.id == id }) {
                bombViewModels[id] = BombViewModel(bomb: bomb)
            }
        }
    }

    private func pruneOccupantViewModels() {
        let liveMoleIDs = Set(engine.moles.map(\.id))
        let liveBombIDs = Set(engine.bombs.map(\.id))
        moleViewModels = moleViewModels.filter { liveMoleIDs.contains($0.key) }
        bombViewModels = bombViewModels.filter { liveBombIDs.contains($0.key) }
    }

    private func clearOccupantViewModels() {
        effects.reset()
        moleViewModels.removeAll()
        bombViewModels.removeAll()
        lastPop = nil
        lastStrike = nil
    }
}

extension GameViewModel {
    static var preview: GameViewModel {
        let viewModel = makeSample(scoreViewModel: .preview, audioManager: AudioManager(), hits: 3)
        viewModel.spawnMole(at: GridPosition(column: 0, row: 0))
        viewModel.spawnMole(at: GridPosition(column: 2, row: 1), wearsHat: true)
        viewModel.spawnBomb(at: GridPosition(column: 2, row: 2))
        return viewModel
    }

    static var gameOverPreview: GameViewModel {
        makeGameOverSample(scoreViewModel: .preview, audioManager: AudioManager(), hits: 6)
    }

    /// A round in progress with `hits` consecutive whacks already scored, no
    /// random spawns and the loop not running, for previews and debug screens.
    static func makeSample(scoreViewModel: ScoreViewModel, audioManager: AudioManager, hits: Int) -> GameViewModel {
        let viewModel = GameViewModel(
            scoreViewModel: scoreViewModel,
            audioManager: audioManager,
            configuration: GameEngine.Configuration(spawnInterval: 1_000),
            generator: SeededGenerator(seed: 2026)
        )
        viewModel.engine.start()
        let spot = GridPosition(column: 1, row: 0)
        for _ in 0..<hits {
            viewModel.spawnMole(at: spot)
            viewModel.handleTap(at: spot)
            viewModel.advance(by: GameConstants.moleHitDisplayDuration + GameConstants.hitStopOnHit)
        }
        return viewModel
    }

    static func makeGameOverSample(scoreViewModel: ScoreViewModel, audioManager: AudioManager, hits: Int) -> GameViewModel {
        let viewModel = makeSample(scoreViewModel: scoreViewModel, audioManager: audioManager, hits: hits)
        let bombPositions = [GridPosition(column: 0, row: 2), GridPosition(column: 2, row: 2), GridPosition(column: 1, row: 1)]
        for position in bombPositions.prefix(GameConstants.startingHearts) {
            viewModel.spawnBomb(at: position)
            viewModel.advance(by: GameConstants.bombRiseDuration + GameConstants.hitStopOnBomb)
            viewModel.handleTap(at: position)
        }
        return viewModel
    }
}

extension GameViewModel {
    /// A game set up for one mode: its timer, hearts, spawn mix and seed.
    convenience init(
        rules: ModeRules,
        scoreViewModel: ScoreViewModel,
        audioManager: AudioManager,
        countdown: RoundCountdown = .standard,
        settings: AppSettings? = nil,
        wallet: Wallet? = nil
    ) {
        self.init(
            scoreViewModel: scoreViewModel,
            audioManager: audioManager,
            configuration: rules.configuration,
            generator: rules.makeGenerator(),
            countdown: countdown,
            settings: settings,
            wallet: wallet,
            mode: rules.mode,
            thresholds: rules.thresholds,
            stage: rules.stage
        )
    }
}
