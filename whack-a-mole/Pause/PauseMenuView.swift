import SwiftUI

/// Shown over a paused round: carry on, start again, or leave.
struct PauseMenuView: View {
    var onResume: () -> Void = {}
    var onRestart: () -> Void = {}
    var onQuit: () -> Void = {}

    var body: some View {
        ZStack {
            Theme.outline.opacity(0.72)
                .ignoresSafeArea()
                .accessibilityHidden(true)
            SignPanel(title: String(localized: "PAUSED")) {
                VStack(spacing: 14) {
                    Button("Resume", action: onResume)
                        .buttonStyle(.candy(.primary, size: .large))
                    HStack(spacing: 14) {
                        Button("Restart", action: onRestart)
                            .buttonStyle(.candy(.secondary))
                        Button("Quit", action: onQuit)
                            .buttonStyle(.candy(.danger))
                    }
                }
                .padding(.top, 8)
            }
            .fixedSize()
        }
    }
}

#Preview {
    ZStack {
        CarnivalBackgroundView()
        PauseMenuView()
    }
}
