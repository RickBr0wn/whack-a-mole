import CoreGraphics
import Foundation

/// The word shouted in a comic burst, and how loud it looks.
nonisolated enum ComicWord: String, CaseIterable, Equatable, Sendable {
    case pow = "POW!"
    case bonk = "BONK!"
    case wham = "WHAM!"
    case ow = "OW!"
    case clank = "CLANK!"
    case boom = "BOOM!"
    case miss = "MISS"
    case perfect = "PERFECT!"
    case king = "THE KING!"
    case knockout = "K.O.!"

    /// Hits cycle through these so consecutive whacks don't all say the same thing.
    static let hitWords: [ComicWord] = [.pow, .bonk, .wham, .ow]

    var isLoud: Bool { self != .miss }

    /// The word as shown, in the player's language. The raw value stays
    /// English because it's an identifier.
    var text: String {
        switch self {
        case .pow: String(localized: "POW!")
        case .bonk: String(localized: "BONK!")
        case .wham: String(localized: "WHAM!")
        case .ow: String(localized: "OW!")
        case .clank: String(localized: "CLANK!")
        case .boom: String(localized: "BOOM!")
        case .miss: String(localized: "MISS")
        case .perfect: String(localized: "PERFECT!")
        case .king: String(localized: "THE KING!")
        case .knockout: String(localized: "K.O.!")
        }
    }

    /// Size relative to a normal hit burst.
    var scale: CGFloat {
        switch self {
        case .boom: 1.35
        case .perfect: 1.3
        case .king: 1.4
        case .knockout: 1.6
        case .miss: 0.75
        default: 1
        }
    }
}

/// A comic burst over a hole, with the points scored (if any) floating up.
nonisolated struct ComicPop: Identifiable, Equatable, Sendable {
    let id: UUID
    let position: GridPosition
    let word: ComicWord
    let points: Int?
    /// A small tilt, alternating left and right, so bursts feel hand-placed.
    let tilt: Double

    init(id: UUID = UUID(), position: GridPosition, word: ComicWord, points: Int?, tilt: Double) {
        self.id = id
        self.position = position
        self.word = word
        self.points = points
        self.tilt = tilt
    }
}

/// Turns game events into comic pops. Hits take the next word in the cycle.
nonisolated struct ComicPopDirector: Equatable, Sendable {
    private(set) var hitCount = 0
    private var popCount = 0
    private var lastHitPoints = 0

    mutating func pop(for event: GameEvent) -> ComicPop? {
        let made: (GridPosition, ComicWord, Int?)
        switch event {
        case .hit(_, _, let position, let points):
            made = (position, ComicWord.hitWords[hitCount % ComicWord.hitWords.count], points)
            hitCount += 1
            lastHitPoints = points
        case .perfect(_, let position, let bonus):
            made = (position, .perfect, lastHitPoints + bonus)
        case .cracked(_, let position):
            made = (position, .clank, nil)
        case .emptyTap(let position):
            made = (position, .miss, nil)
        case .bombHit(_, let position):
            made = (position, .boom, nil)
        case .bossAppeared(let position, _):
            made = (position, .king, nil)
        case .bossHit(let position, let remaining) where remaining > 0:
            made = (position, ComicWord.hitWords[hitCount % ComicWord.hitWords.count], nil)
            hitCount += 1
        case .bossDefeated(let position, let bonus):
            made = (position, .knockout, bonus)
        case .spawned, .escaped, .comboChanged, .levelUp, .roundEnded, .heartLost, .feverStarted, .feverEnded,
             .bossHit, .bossHopped, .bossEscaped:
            return nil
        }
        let tilt = popCount.isMultiple(of: 2) ? -8.0 : 7.0
        popCount += 1
        return ComicPop(position: made.0, word: made.1, points: made.2, tilt: tilt)
    }
}

/// A jagged speech-burst outline: spikes around an ellipse, with lengths
/// varied in a fixed pattern so it looks drawn rather than generated.
nonisolated enum BurstGeometry {
    static let spikeLengths: [CGFloat] = [1, 0.86, 0.96, 0.8, 1, 0.9, 0.84, 0.98, 0.88, 0.82, 0.94, 0.86]

    static func vertices(in rect: CGRect, spikes: Int, innerRatio: CGFloat) -> [CGPoint] {
        guard spikes >= 3 else { return [] }
        let centre = CGPoint(x: rect.midX, y: rect.midY)
        let radiusX = rect.width / 2
        let radiusY = rect.height / 2
        return (0..<(spikes * 2)).map { index in
            let angle = Double(index) / Double(spikes * 2) * 2 * .pi - .pi / 2
            let reach: CGFloat = index.isMultiple(of: 2)
                ? spikeLengths[(index / 2) % spikeLengths.count]
                : innerRatio
            return CGPoint(
                x: centre.x + CGFloat(cos(angle)) * radiusX * reach,
                y: centre.y + CGFloat(sin(angle)) * radiusY * reach
            )
        }
    }
}
