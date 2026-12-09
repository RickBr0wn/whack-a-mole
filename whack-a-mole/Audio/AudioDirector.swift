import Foundation

final class AudioDirector: GameEventListener {
    /// The hit squeak climbs a semitone every few combo hits, so a streak
    /// audibly builds; it tops out before it gets shrill.
    nonisolated static let comboStepsPerSemitone = 5
    nonisolated static let maxComboSemitones = 7

    private let player: SoundPlaying

    init(player: SoundPlaying) {
        self.player = player
    }

    nonisolated static func cues(for event: GameEvent) -> [SoundCue] {
        switch event {
        case .hit(_, let kind, _, _):
            switch kind {
            case .goldenMole: [.hit, .goldenChime]
            case .iceMole: [.hit, .iceShimmer]
            case .mole, .hatMole, .bomb: [.hit]
            }
        case .cracked: [.helmetClank]
        case .bombHit: [.bombBlast]
        case .emptyTap: [.miss]
        case .heartLost: [.heartLost]
        case .feverStarted: [.feverFanfare]
        case .perfect: [.perfect]
        case .roundEnded: [.roundOver]
        case .bossAppeared: [.kingRoar]
        case .bossHit: [.hit, .helmetClank]
        case .bossDefeated: [.bombBlast, .victoryFanfare]
        case .spawned, .escaped, .comboChanged, .levelUp, .feverEnded, .bossHopped, .bossEscaped: []
        }
    }

    nonisolated static func comboPitch(_ combo: Int) -> Double {
        let semitones = min(maxComboSemitones, max(0, combo) / comboStepsPerSemitone)
        return pow(2, Double(semitones) / 12)
    }

    /// The sounds for one batch of events. A hit is pitched by the combo it
    /// produced, which arrives in the same batch.
    nonisolated static func requests(for events: [GameEvent]) -> [SoundRequest] {
        let combo = events.reduce(nil as Int?) { latest, event in
            if case .comboChanged(_, let to) = event { return to }
            return latest
        }
        return events.flatMap { event in
            cues(for: event).map { cue in
                SoundRequest(cue: cue, pitch: cue == .hit ? comboPitch(combo ?? 0) : 1)
            }
        }
    }

    func handle(_ events: [GameEvent]) {
        let requests = Self.requests(for: events)
        guard !requests.isEmpty else { return }
        let player = player
        Task {
            for request in requests {
                await player.play(request)
            }
        }
    }
}
