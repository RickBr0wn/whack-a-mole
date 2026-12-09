import CoreGraphics
import Foundation
import Observation

/// Where each signpost sits: evenly spaced left to right along one smooth
/// S-curve (down, then up), so the order reads at a glance.
nonisolated enum StageMapLayout {
    static func points(count: Int, in size: CGSize, inset: CGFloat) -> [CGPoint] {
        guard count > 0 else { return [] }
        let width = max(0, size.width - inset * 2)
        let amplitude = max(0, size.height / 2 - inset)
        return (0..<count).map { index in
            let t = count == 1 ? 0.5 : CGFloat(index) / CGFloat(count - 1)
            return CGPoint(
                x: inset + width * t,
                y: size.height / 2 + amplitude * 0.9 * sin(t * 2 * .pi)
            )
        }
    }
}

@Observable
@MainActor
final class StageMapViewModel {
    let progress: StageProgress

    init(progress: StageProgress) {
        self.progress = progress
    }

    var stages: [ClassicStage] { StageCatalog.stages }
    var currentStage: Int { progress.currentStage }
    var starsText: String { "\(progress.totalStars)/\(progress.maxStars)" }

    func isUnlocked(_ stage: Int) -> Bool { progress.isUnlocked(stage) }
    func stars(for stage: Int) -> Int { progress.stars(for: stage) }
    func isBossStage(_ stage: Int) -> Bool { ClassicStage.bossStages.contains(stage) }

    func accessibilityLabel(for stage: Int) -> String {
        let name = isBossStage(stage) ? String(localized: "Stage \(stage), King Mole") : String(localized: "Stage \(stage)")
        guard isUnlocked(stage) else { return String(localized: "\(name), locked") }
        return String(localized: "\(name), \(stars(for: stage)) of 3 stars")
    }
}

extension StageMapViewModel {
    /// Partway through: the first four stages cleared with mixed stars.
    static var preview: StageMapViewModel {
        StageMapViewModel(progress: StageProgress(stars: [1: 3, 2: 2, 3: 3, 4: 1]))
    }
}
