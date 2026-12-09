import SwiftUI

/// Lets any view play a sound without knowing about the audio stack.
/// Defaults to silence, so previews and tests make no noise.
struct SoundEffect: Sendable {
    let play: @Sendable (SoundRequest) -> Void

    static let silent = SoundEffect { _ in }

    func callAsFunction(_ cue: SoundCue, pitch: Double = 1) {
        play(SoundRequest(cue: cue, pitch: pitch))
    }
}

extension EnvironmentValues {
    @Entry var playSound: SoundEffect = .silent
}

/// Clicks when a button goes down, not when it's released, so the sound
/// lines up with the button visibly sinking.
struct PressClickSound: ViewModifier {
    let isPressed: Bool
    @Environment(\.playSound) private var playSound

    func body(content: Content) -> some View {
        content.onChange(of: isPressed) { _, pressed in
            if pressed { playSound(.buttonClick) }
        }
    }
}
