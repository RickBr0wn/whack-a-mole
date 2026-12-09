import SwiftUI

struct SettingsView: View {
    @Bindable var viewModel: SettingsViewModel
    var onClose: () -> Void = {}

    var body: some View {
        ZStack {
            Theme.outline.opacity(0.72)
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)
                .accessibilityHidden(true)
            if viewModel.isConfirmingReset {
                confirmation
            } else {
                panel
            }
        }
        .animation(.easeOut(duration: 0.15), value: viewModel.isConfirmingReset)
    }

    private var panel: some View {
        SignPanel(title: String(localized: "SETTINGS")) {
            VStack(alignment: .leading, spacing: 12) {
                row(icon: .music, label: String(localized: "MUSIC")) {
                    CandySlider(value: $viewModel.musicVolume)
                        .accessibilityLabel("Music volume")
                }
                row(icon: .speakerOn, label: String(localized: "SOUND FX")) {
                    CandySlider(value: $viewModel.effectsVolume)
                        .accessibilityLabel("Sound effects volume")
                }
                row(icon: nil, label: String(localized: "HAPTICS")) {
                    Toggle("Haptics", isOn: $viewModel.hapticsEnabled)
                        .toggleStyle(CandyToggleStyle())
                        .labelsHidden()
                        .accessibilityLabel("Haptics")
                }
                row(icon: nil, label: viewModel.isReduceMotionForcedBySystem ? String(localized: "REDUCE MOTION (SYSTEM)") : String(localized: "REDUCE MOTION")) {
                    Toggle("Reduce Motion", isOn: $viewModel.reduceMotion)
                        .toggleStyle(CandyToggleStyle())
                        .labelsHidden()
                        .disabled(viewModel.isReduceMotionForcedBySystem)
                        .opacity(viewModel.isReduceMotionForcedBySystem ? 0.5 : 1)
                        .accessibilityLabel("Reduce motion")
                }
                HStack(spacing: 14) {
                    Button("Reset Progress", action: viewModel.requestReset)
                        .buttonStyle(.candy(.danger))
                    Spacer(minLength: 0)
                    Button("Done", action: onClose)
                        .buttonStyle(.candy(.primary))
                }
                .padding(.top, 4)
            }
        }
        .fixedSize()
    }

    private var confirmation: some View {
        SignPanel(title: String(localized: "RESET?")) {
            VStack(spacing: 16) {
                CarnivalText(String(localized: "Coins, stars and best scores\nwill be wiped for good."), size: 20)
                    .multilineTextAlignment(.center)
                HStack(spacing: 14) {
                    Button("Cancel", action: viewModel.cancelReset)
                        .buttonStyle(.candy(.secondary))
                    Button("Reset", action: viewModel.confirmReset)
                        .buttonStyle(.candy(.danger))
                }
            }
        }
        .fixedSize()
    }

    private func row<Control: View>(icon: CarnivalIcon?, label: String, @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Color.clear
                if let icon { IconView(icon: icon, size: 24) }
            }
            .frame(width: 26, height: 26)
            CarnivalText(label, size: 20, fill: Theme.gold)
            Spacer(minLength: 24)
            control()
        }
    }
}

#Preview {
    ZStack {
        CarnivalBackgroundView()
        SettingsView(viewModel: .preview)
    }
}
