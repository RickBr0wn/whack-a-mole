import Foundation

/// A haptic the game can play, independent of how the device produces it.
nonisolated enum HapticFeedback: Equatable, Sendable {
    case lightImpact
    case mediumImpact
    case rigidImpact
    case heavyImpact
    case error
    case success
}

@MainActor
protocol HapticPlaying: AnyObject {
    func play(_ feedback: HapticFeedback)
}

/// Whether haptics are on. Stored now so the settings screen (Phase 22) only
/// has to show a toggle; defaults to on.
nonisolated struct HapticsSettings {
    static let isEnabledKey = "isHapticsEnabled"

    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
    }

    var isEnabled: Bool {
        get { userDefaults.object(forKey: Self.isEnabledKey) as? Bool ?? true }
        nonmutating set { userDefaults.set(newValue, forKey: Self.isEnabledKey) }
    }
}
