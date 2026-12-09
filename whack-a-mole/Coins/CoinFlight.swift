import CoreGraphics
import Foundation

/// The coins that fly from a round's "+N" into the wallet on the results
/// screen. A handful of coins stand for the whole amount; the wallet total
/// rises as each one lands.
nonisolated struct CoinFlight: Equatable, Sendable {
    static let maxCoins = 8
    static let flightDuration: TimeInterval = 0.45
    static let launchGap: TimeInterval = 0.09

    let earned: Int
    let walletBefore: Int
    let start: TimeInterval

    var coinCount: Int { min(earned, Self.maxCoins) }

    func launchTime(_ index: Int) -> TimeInterval {
        start + Double(index) * Self.launchGap
    }

    func landingTime(_ index: Int) -> TimeInterval {
        launchTime(index) + Self.flightDuration
    }

    var endTime: TimeInterval {
        coinCount == 0 ? start : landingTime(coinCount - 1)
    }

    /// 0 before launch, 1 once landed; nil when that coin isn't in the air.
    func progress(of index: Int, at elapsed: TimeInterval) -> Double? {
        guard elapsed >= launchTime(index), elapsed < landingTime(index) else { return nil }
        return min(1, (elapsed - launchTime(index)) / Self.flightDuration)
    }

    func landed(at elapsed: TimeInterval) -> Int {
        (0..<coinCount).filter { elapsed >= landingTime($0) }.count
    }

    /// The wallet total shown so far: each landed coin carries an equal share,
    /// and the last one brings it to the exact final balance.
    func displayedWallet(at elapsed: TimeInterval) -> Int {
        guard coinCount > 0 else { return walletBefore }
        let landed = landed(at: elapsed)
        return walletBefore + earned * landed / coinCount
    }

    /// A point on a hop from `from` to `to`, rising by `arc` at the middle.
    /// Eased so coins leave quickly and settle into the wallet.
    static func point(progress: Double, from: CGPoint, to: CGPoint, arc: CGFloat) -> CGPoint {
        let p = CGFloat(min(1, max(0, progress)))
        let eased = 1 - (1 - p) * (1 - p)
        return CGPoint(
            x: from.x + (to.x - from.x) * eased,
            y: from.y + (to.y - from.y) * eased - arc * 4 * p * (1 - p)
        )
    }
}
