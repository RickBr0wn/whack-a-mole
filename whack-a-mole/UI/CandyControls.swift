import SwiftUI

/// Maps a horizontal drag position on a track to a 0...1 value.
nonisolated enum SliderGeometry {
    static func value(atX x: CGFloat, trackWidth: CGFloat, knobDiameter: CGFloat) -> Double {
        let usable = trackWidth - knobDiameter
        guard usable > 0 else { return 0 }
        return Double(min(1, max(0, (x - knobDiameter / 2) / usable)))
    }

    static func knobCentreX(value: Double, trackWidth: CGFloat, knobDiameter: CGFloat) -> CGFloat {
        knobDiameter / 2 + CGFloat(min(1, max(0, value))) * (trackWidth - knobDiameter)
    }
}

/// A chunky wooden track that fills with grass, with a gold knob to drag.
struct CandySlider: View {
    @Binding var value: Double
    var width: CGFloat = 220
    var step = 0.1

    private let height: CGFloat = 22
    private let knob: CGFloat = 34

    var body: some View {
        let centre = SliderGeometry.knobCentreX(value: value, trackWidth: width, knobDiameter: knob)
        ZStack(alignment: .leading) {
            Capsule().fill(Theme.woodDark)
            Capsule()
                .fill(LinearGradient(colors: [Theme.grass, Theme.grassDark], startPoint: .top, endPoint: .bottom))
                .frame(width: max(height, centre + knob * 0.2))
            Capsule().strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth)
            Circle()
                .fill(Theme.gold)
                .overlay(alignment: .top) {
                    Ellipse().fill(.white.opacity(0.35)).frame(width: knob * 0.5, height: knob * 0.22).padding(.top, knob * 0.12)
                }
                .overlay { Circle().strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
                .frame(width: knob, height: knob)
                .offset(x: centre - knob / 2)
        }
        .frame(width: width, height: knob)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { drag in
                    value = SliderGeometry.value(atX: drag.location.x, trackWidth: width, knobDiameter: knob)
                }
        )
        .accessibilityElement()
        .accessibilityValue(SettingsViewModel.percentText(value))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(1, value + step)
            case .decrement: value = max(0, value - step)
            @unknown default: break
            }
        }
    }
}

/// An on/off switch in the candy style: green and knob right when on.
struct CandyToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        let isOn = configuration.isOn
        Button {
            configuration.isOn.toggle()
        } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule()
                    .fill(isOn ? Theme.grass : Theme.woodDark)
                    .overlay { Capsule().strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
                Circle()
                    .fill(Theme.cream)
                    .overlay { Circle().strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
                    .padding(3)
            }
            .frame(width: 64, height: 34)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: isOn)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Toggle"))
        .accessibilityValue(isOn ? String(localized: "On") : String(localized: "Off"))
    }
}

#Preview {
    @Previewable @State var volume = 0.6
    @Previewable @State var isOn = true
    VStack(spacing: 30) {
        CandySlider(value: $volume)
        Toggle("Haptics", isOn: $isOn).toggleStyle(CandyToggleStyle()).labelsHidden()
    }
    .padding(40)
    .background(Theme.wood)
}
