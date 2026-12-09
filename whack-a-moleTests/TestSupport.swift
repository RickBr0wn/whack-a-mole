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
    let userDefaults = makeIsolatedUserDefaults()
    userDefaults.set(true, forKey: AudioManager.isMutedKey)
    return AudioManager(userDefaults: userDefaults)
}
