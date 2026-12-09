import Foundation

nonisolated enum SoundCue: CaseIterable, Sendable {
    case hit
    case miss
    case helmetClank
    case bombBlast
    case goldenChime
    case iceShimmer
    case heartLost
    case feverFanfare
    case perfect
    case roundOver
    case buttonClick
    case starDing
    case coinClink
    case kingRoar
    case toySqueak
    case panClang
    case chickenSquawk
    case victoryFanfare

    /// Percussive sounds get a random ±6% pitch nudge each time so repeats
    /// don't sound mechanical; tuned jingles stay in tune.
    var variesPitch: Bool {
        switch self {
        case .hit, .miss, .helmetClank, .bombBlast, .buttonClick, .coinClink, .toySqueak, .panClang, .chickenSquawk: true
        case .goldenChime, .iceShimmer, .heartLost, .feverFanfare, .perfect, .roundOver, .starDing, .kingRoar, .victoryFanfare: false
        }
    }
}

/// A cue to play and how much to transpose it (1 is as designed).
nonisolated struct SoundRequest: Equatable, Sendable {
    let cue: SoundCue
    var pitch: Double = 1
}

nonisolated protocol SoundPlaying: Sendable {
    func play(_ request: SoundRequest) async
}

nonisolated enum PitchJitter {
    static let range = 0.06

    /// Maps a 0...1 roll to a pitch within ±6% of `base`.
    static func pitch(base: Double, roll: Double) -> Double {
        base * (1 + (roll * 2 - 1) * range)
    }
}
