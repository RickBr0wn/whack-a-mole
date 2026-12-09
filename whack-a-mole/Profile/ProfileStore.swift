import Foundation

/// Loads and saves the player's `Profile` as JSON in Application Support.
/// Writes are atomic, so a crash mid-save leaves the previous file intact.
actor ProfileStore {
    static let fileName = "profile.json"
    /// Where the game kept these two values before the profile existed.
    nonisolated static let legacyHighScoreKey = "highScore"
    nonisolated static let legacyMutedKey = "isSoundMuted"

    private let directory: URL
    private let legacyDefaults: UserDefaults
    private var profile: Profile?
    /// Set when the file on disk was written by a newer version of the game:
    /// it is read but never overwritten, so updating back doesn't lose data.
    private(set) var isReadOnly = false

    init(directory: URL? = nil, legacyDefaults: UserDefaults = .standard) {
        self.directory = directory ?? URL.applicationSupportDirectory
        self.legacyDefaults = legacyDefaults
    }

    var fileURL: URL { directory.appending(path: Self.fileName) }

    func load() -> Profile {
        if let profile { return profile }
        let loaded = readFromDisk() ?? migrateFromLegacy()
        profile = loaded
        return loaded
    }

    @discardableResult
    func update(_ change: @Sendable (inout Profile) -> Void) -> Profile {
        var updated = load()
        change(&updated)
        profile = updated
        save(updated)
        return updated
    }

    private func readFromDisk() -> Profile? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        do {
            let decoded = try JSONDecoder().decode(Profile.self, from: data)
            isReadOnly = decoded.version > Profile.currentVersion
            return decoded
        } catch {
            quarantineCorruptFile()
            return nil
        }
    }

    /// A file that won't decode is moved aside rather than deleted, so it can
    /// be recovered by hand, and the player starts from their legacy values.
    private func quarantineCorruptFile() {
        let stamp = Int(Date().timeIntervalSince1970)
        let destination = directory.appending(path: "profile.corrupt-\(stamp).json")
        try? FileManager.default.moveItem(at: fileURL, to: destination)
    }

    private func migrateFromLegacy() -> Profile {
        var migrated = Profile()
        let legacyBest = legacyDefaults.integer(forKey: Self.legacyHighScoreKey)
        if legacyBest > 0 { migrated.bestScores[.classic] = legacyBest }
        migrated.settings.isMuted = legacyDefaults.bool(forKey: Self.legacyMutedKey)
        save(migrated)
        return migrated
    }

    /// A failed save (say, a full disk) keeps the profile in memory for this
    /// session and retries on the next change; there's nothing to show the player.
    private func save(_ profile: Profile) {
        guard !isReadOnly else { return }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(profile) else { return }
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: fileURL, options: .atomic)
    }
}
