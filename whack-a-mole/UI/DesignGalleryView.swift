#if DEBUG
import SwiftUI

/// Debug-only page showing every design-system component, so visual changes
/// can be screenshot-checked with `DEBUG_SCREEN=gallery`.
struct DesignGalleryView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                section("CarnivalText") {
                    HStack(alignment: .bottom, spacing: 24) {
                        CarnivalText("WHACK!", size: 56, fill: Theme.mustard)
                        CarnivalText("12,450", size: 40)
                        CarnivalText("×3", size: 32, fill: Theme.tentRed)
                        CarnivalText("PERFECT!", size: 24, fill: Theme.gold)
                        CarnivalText("Best 4,100", size: 16)
                    }
                }
                section("CandyButton") {
                    HStack(alignment: .center, spacing: 20) {
                        Button("PLAY") {}.buttonStyle(.candy(.primary, size: .large))
                        Button("Retry") {}.buttonStyle(.candy(.primary))
                        Button("Shop") {}.buttonStyle(.candy(.secondary))
                        Button("Quit") {}.buttonStyle(.candy(.danger))
                        Button("Locked") {}.buttonStyle(.candy(.secondary)).disabled(true)
                    }
                }
            }
            .padding(24)
        }
        .background(Theme.sky.ignoresSafeArea())
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(.carnivalCaption)
                .foregroundStyle(Theme.outline)
            content()
        }
    }
}

#Preview {
    DesignGalleryView()
}
#endif
