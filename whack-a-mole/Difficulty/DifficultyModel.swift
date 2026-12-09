import Foundation

nonisolated struct DifficultyModel: Equatable, Sendable {
    var level: Int
    var spawnInterval: TimeInterval
    var visibleDuration: TimeInterval

    init(
        level: Int = 1,
        spawnInterval: TimeInterval = GameConstants.defaultSpawnInterval,
        visibleDuration: TimeInterval = GameConstants.defaultMoleVisibleDuration
    ) {
        self.level = level
        self.spawnInterval = spawnInterval
        self.visibleDuration = visibleDuration
    }
}
