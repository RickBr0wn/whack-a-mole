import Foundation
@testable import whack_a_mole

final class ManualFrameClock: FrameClock {
    var currentTime: TimeInterval = 100

    func now() -> TimeInterval { currentTime }

    func waitForNextFrame() async throws {
        try await Task.sleep(for: .seconds(3_600))
    }
}

func makeIsolatedUserDefaults() -> UserDefaults {
    UserDefaults(suiteName: "test-\(UUID().uuidString)")!
}

/// A real AudioManager that stays muted: gameplay tests trigger sounds and
/// music as a side effect, and muted means the audio engine never starts.
func makeSilentAudioManager() -> AudioManager {
    AudioManager(isMuted: true)
}

/// A profile store in its own temporary folder, so tests never read or write
/// the real save file.
func makeTemporaryProfileStore(legacyDefaults: UserDefaults = makeIsolatedUserDefaults()) -> (ProfileStore, URL) {
    let directory = FileManager.default.temporaryDirectory.appending(path: "ProfileTests-\(UUID().uuidString)")
    return (ProfileStore(directory: directory, legacyDefaults: legacyDefaults), directory)
}
