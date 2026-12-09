import Foundation

/// The menu's attract loop: moles take turns peeking out of three holes, each
/// on its own beat, so there's always something moving without it ever
/// becoming busy.
nonisolated enum MenuMoleShow {
    static let holeCount = 3
    static let period: TimeInterval = 3.2
    /// Where in its cycle each hole starts, so they don't move together.
    static let phases: [Double] = [0, 0.38, 0.69]

    /// What pops up, in turn. Mostly ordinary moles, with the special ones
    /// showing up now and then as a teaser.
    static let lineup: [MoleVariant] = [.plain, .helmet, .plain, .golden, .plain, .ice, .helmet, .plain]

    /// 0 when hidden, 1 when fully up.
    static func rise(hole: Int, at time: TimeInterval) -> Double {
        let progress = cycleProgress(hole: hole, at: time)
        switch progress {
        case ..<0.4: return 0
        case ..<0.5: return easeOut((progress - 0.4) / 0.1)
        case ..<0.82: return 1
        case ..<0.9: return 1 - easeIn((progress - 0.82) / 0.08)
        default: return 0
        }
    }

    /// Looks surprised for the first moment it's up, then settles.
    static func isSurprised(hole: Int, at time: TimeInterval) -> Bool {
        let progress = cycleProgress(hole: hole, at: time)
        return progress >= 0.5 && progress < 0.58
    }

    static func variant(hole: Int, at time: TimeInterval) -> MoleVariant {
        let cycle = Int((time / period + phases[hole]).rounded(.down))
        let index = ((cycle * holeCount + hole) % lineup.count + lineup.count) % lineup.count
        return lineup[index]
    }

    private static func cycleProgress(hole: Int, at time: TimeInterval) -> Double {
        let raw = (time / period + phases[hole]).truncatingRemainder(dividingBy: 1)
        return raw < 0 ? raw + 1 : raw
    }

    private static func easeOut(_ t: Double) -> Double { 1 - pow(1 - t, 3) }
    private static func easeIn(_ t: Double) -> Double { t * t }
}
