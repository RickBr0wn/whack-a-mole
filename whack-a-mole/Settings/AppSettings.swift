import Foundation
import Observation

/// The player's live settings, shared by every screen that needs them.
/// Changes are reported through `onChange` so they can be applied and saved.
@Observable
@MainActor
final class AppSettings {
    var values: Profile.Settings {
        didSet {
            guard values != oldValue else { return }
            onChange?(values)
        }
    }

    /// The system Reduce Motion accessibility setting, mirrored from the view layer.
    var systemReduceMotion = false

    @ObservationIgnored
    var onChange: ((Profile.Settings) -> Void)?

    init(values: Profile.Settings = Profile.Settings()) {
        self.values = values
    }

    /// Honour either the in-game switch or the system setting.
    var reducesMotion: Bool { values.reduceMotion || systemReduceMotion }
    var hapticsEnabled: Bool { values.hapticsEnabled }

    /// Loads saved values without reporting them as a change.
    func restore(_ saved: Profile.Settings) {
        let handler = onChange
        onChange = nil
        values = saved
        onChange = handler
    }
}
