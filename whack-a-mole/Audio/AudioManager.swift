import Foundation

/// Plays sound cues through the synthesizer, and remembers whether the
/// player has muted the game.
actor AudioManager: SoundPlaying {
    nonisolated static let isMutedKey = "isSoundMuted"

    private let synth = AudioSynth()
    private var isMuted: Bool
    private var hasTriedToStart = false
    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        self.isMuted = userDefaults.bool(forKey: Self.isMutedKey)
    }

    func setMuted(_ muted: Bool) {
        isMuted = muted
        userDefaults.set(muted, forKey: Self.isMutedKey)
    }

    func play(_ request: SoundRequest) async {
        guard !isMuted else { return }
        await startIfNeeded()
        let pitch = request.cue.variesPitch
            ? PitchJitter.pitch(base: request.pitch, roll: Double.random(in: 0...1))
            : request.pitch
        for note in SoundBank.notes(for: request.cue) {
            await synth.play(note.patch, pitch: pitch, delay: note.delay)
        }
    }

    func play(_ cue: SoundCue) async {
        await play(SoundRequest(cue: cue))
    }

    /// The engine starts on the first sound rather than at launch, so a
    /// muted player never spins up the audio hardware.
    private func startIfNeeded() async {
        guard !hasTriedToStart else { return }
        hasTriedToStart = true
        try? await synth.start()
    }

    nonisolated static func loadIsMuted(userDefaults: UserDefaults = .standard) -> Bool {
        userDefaults.bool(forKey: isMutedKey)
    }
}
