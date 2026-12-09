import Foundation

/// The audio front door: plays sound cues and music through the synthesizer,
/// and owns the player's mute setting so nothing else has to check it.
actor AudioManager: SoundPlaying, MusicPlaying {
    private let synth = AudioSynth()
    private(set) var isMuted: Bool
    private(set) var effectsVolume = 1.0
    private let onMuteChange: @Sendable (Bool) async -> Void
    private var hasTriedToStart = false
    /// What should be playing when unmuted.
    private(set) var music: MusicState = .silent
    init(isMuted: Bool = false, onMuteChange: @escaping @Sendable (Bool) async -> Void = { _ in }) {
        self.isMuted = isMuted
        self.onMuteChange = onMuteChange
    }

    /// The player's choice: applied and saved.
    func setMuted(_ muted: Bool) async {
        await restoreMuted(muted)
        await onMuteChange(muted)
    }

    /// Applies a saved setting without saving it again.
    func restoreMuted(_ muted: Bool) async {
        isMuted = muted
        await applyMusic()
    }

    func setVolumes(music: Double, effects: Double) async {
        effectsVolume = effects
        await synth.setMusicVolume(music)
    }

    func setMusic(_ state: MusicState) async {
        guard state != music else { return }
        music = state
        await applyMusic()
    }

    private func applyMusic() async {
        let audible = isMuted ? .silent : music
        if audible.song != nil { await startIfNeeded() }
        await synth.setMusic(audible)
    }

    func play(_ request: SoundRequest) async {
        guard !isMuted else { return }
        await startIfNeeded()
        let pitch = request.cue.variesPitch
            ? PitchJitter.pitch(base: request.pitch, roll: Double.random(in: 0...1))
            : request.pitch
        for note in SoundBank.notes(for: request.cue) {
            var patch = note.patch
            patch.gain *= effectsVolume
            await synth.play(patch, pitch: pitch, delay: note.delay)
        }
    }

    /// The engine starts on the first sound rather than at launch, so a
    /// muted player never spins up the audio hardware.
    private func startIfNeeded() async {
        guard !hasTriedToStart else { return }
        hasTriedToStart = true
        try? await synth.start()
    }
}
