import UIKit

/// Plays haptics with UIKit's feedback generators. Generators are kept and
/// primed so the first tap of a round isn't delayed while the engine spins up.
@MainActor
final class SystemHapticPlayer: HapticPlaying {
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let notification = UINotificationFeedbackGenerator()

    init() {
        [light, medium, rigid, heavy].forEach { $0.prepare() }
        notification.prepare()
    }

    func play(_ feedback: HapticFeedback) {
        switch feedback {
        case .lightImpact: light.impactOccurred()
        case .mediumImpact: medium.impactOccurred()
        case .rigidImpact: rigid.impactOccurred()
        case .heavyImpact: heavy.impactOccurred()
        case .error: notification.notificationOccurred(.error)
        case .success: notification.notificationOccurred(.success)
        }
    }
}
