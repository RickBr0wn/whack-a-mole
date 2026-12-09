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

/// A real AudioManager that never plays: gameplay tests trigger sound cues as a
/// side effect, and real AVAudioPlayers outliving their test can crash the run.
func makeSilentAudioManager() -> AudioManager {
    let userDefaults = makeIsolatedUserDefaults()
    userDefaults.set(true, forKey: AudioManager.isMutedKey)
    return AudioManager(userDefaults: userDefaults)
}
