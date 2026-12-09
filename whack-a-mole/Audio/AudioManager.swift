import AVFoundation

actor AudioManager: SoundPlaying {
    nonisolated static let isMutedKey = "isSoundMuted"

    private var players: [SoundCue: AVAudioPlayer] = [:]
    private var isMuted: Bool
    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        self.isMuted = userDefaults.bool(forKey: Self.isMutedKey)
        for cue in SoundCue.allCases {
            players[cue] = Self.loadPlayer(named: cue.resourceName)
        }
    }

    /// Freeing an AVAudioPlayer mid-sound leaves AVFoundation a pending
    /// main-thread callback aimed at the freed player, which crashes.
    deinit {
        for player in players.values {
            player.stop()
        }
    }

    func setMuted(_ muted: Bool) {
        isMuted = muted
        userDefaults.set(muted, forKey: Self.isMutedKey)
    }

    func play(_ cue: SoundCue) {
        guard !isMuted, let player = players[cue] else { return }
        player.stop()
        player.currentTime = 0
        player.play()
    }

    private static func loadPlayer(named name: String) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else {
            return nil
        }
        return try? AVAudioPlayer(contentsOf: url)
    }

    nonisolated static func loadIsMuted(userDefaults: UserDefaults = .standard) -> Bool {
        userDefaults.bool(forKey: isMutedKey)
    }
}
