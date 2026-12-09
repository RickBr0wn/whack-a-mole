import Foundation
import Observation

@Observable
@MainActor
final class SettingsViewModel {
    let settings: AppSettings
    /// True while the "are you sure?" step of Reset Progress is showing.
    private(set) var isConfirmingReset = false
    private(set) var didReset = false

    @ObservationIgnored
    private let onResetProgress: () -> Void

    init(settings: AppSettings, onResetProgress: @escaping () -> Void = {}) {
        self.settings = settings
        self.onResetProgress = onResetProgress
    }

    var musicVolume: Double {
        get { settings.values.musicVolume }
        set { settings.values.musicVolume = Self.clamped(newValue) }
    }

    var effectsVolume: Double {
        get { settings.values.effectsVolume }
        set { settings.values.effectsVolume = Self.clamped(newValue) }
    }

    var hapticsEnabled: Bool {
        get { settings.values.hapticsEnabled }
        set { settings.values.hapticsEnabled = newValue }
    }

    var reduceMotion: Bool {
        get { settings.values.reduceMotion }
        set { settings.values.reduceMotion = newValue }
    }

    /// Reduce Motion is forced on by the system setting; the switch shows that.
    var isReduceMotionForcedBySystem: Bool { settings.systemReduceMotion }

    func requestReset() {
        didReset = false
        isConfirmingReset = true
    }

    func cancelReset() {
        isConfirmingReset = false
    }

    func confirmReset() {
        guard isConfirmingReset else { return }
        isConfirmingReset = false
        didReset = true
        onResetProgress()
    }

    static func percentText(_ volume: Double) -> String {
        "\(Int((volume * 100).rounded()))%"
    }

    private static func clamped(_ value: Double) -> Double {
        min(1, max(0, value))
    }
}

extension SettingsViewModel {
    static var preview: SettingsViewModel {
        var values = Profile.Settings()
        values.musicVolume = 0.6
        values.reduceMotion = true
        return SettingsViewModel(settings: AppSettings(values: values))
    }
}
