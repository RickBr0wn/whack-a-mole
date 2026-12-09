import SwiftUI

/// Applies the current screen shake to its content. The timeline only runs
/// while a shake is in progress.
struct ShakeModifier: ViewModifier {
    let shake: ScreenShake

    @State private var isShaking = false

    func body(content: Content) -> some View {
        TimelineView(.animation(paused: !isShaking)) { timeline in
            let offset = shake.offset(at: timeline.date.timeIntervalSinceReferenceDate)
            content
                .rotationEffect(.degrees(offset.rotation))
                .offset(x: offset.x, y: offset.y)
        }
        .task(id: shake) {
            let remaining = shake.settlesAt - Date.now.timeIntervalSinceReferenceDate
            guard remaining > 0 else { return }
            isShaking = true
            try? await Task.sleep(for: .seconds(remaining))
            isShaking = false
        }
    }
}

extension View {
    func screenShake(_ shake: ScreenShake) -> some View {
        modifier(ShakeModifier(shake: shake))
    }
}

#Preview {
    RoundedRectangle(cornerRadius: 24)
        .fill(Theme.wood)
        .frame(width: 300, height: 200)
        .screenShake(EffectsViewModel.preview.shake)
}
