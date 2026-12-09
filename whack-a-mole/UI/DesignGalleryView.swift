#if DEBUG
import SwiftUI

/// Debug-only page showing every design-system component, so visual changes
/// can be screenshot-checked with `DEBUG_SCREEN=gallery`. Laid out in compact
/// columns so everything fits one landscape screenshot.
struct DesignGalleryView: View {
    var body: some View {
        HStack(alignment: .top, spacing: 32) {
            VStack(alignment: .leading, spacing: 18) {
                section("CarnivalText") {
                    HStack(alignment: .bottom, spacing: 14) {
                        CarnivalText("WHACK!", size: 44, fill: Theme.mustard)
                        CarnivalText("12,450", size: 32)
                    }
                    HStack(alignment: .bottom, spacing: 14) {
                        CarnivalText("×3", size: 28, fill: Theme.warningText)
                        CarnivalText("PERFECT!", size: 22, fill: Theme.gold)
                        CarnivalText("Best 4,100", size: 15)
                    }
                }
                section("CandyButton") {
                    HStack(spacing: 14) {
                        Button("PLAY") {}.buttonStyle(.candy(.primary, size: .large))
                        Button("Locked") {}.buttonStyle(.candy(.secondary)).disabled(true)
                    }
                    HStack(spacing: 14) {
                        Button("Retry") {}.buttonStyle(.candy(.primary))
                        Button("Shop") {}.buttonStyle(.candy(.secondary))
                        Button("Quit") {}.buttonStyle(.candy(.danger))
                    }
                }
            }
            VStack(alignment: .leading, spacing: 18) {
                section("Icons") {
                    HStack(spacing: 10) {
                        ForEach(CarnivalIcon.allCases, id: \.self) { icon in
                            IconView(icon: icon, size: 34)
                        }
                    }
                }
                section("Hammer: raised · impact · squash") {
                    HStack(spacing: 18) {
                        HammerView(angle: HammerSwingCurve.raisedAngle, size: 80)
                        HammerView(size: 80)
                        HammerView(squash: 0.72, size: 80)
                    }
                }
                section("Hammers: mallet · squeaky · pan · chicken · golden") {
                    HStack(spacing: 14) {
                        ForEach(HammerCatalog.all) { style in
                            HammerView(style: style, size: 80)
                        }
                    }
                }
                section("Hearts: full · lost · breaking") {
                    HStack(spacing: 18) {
                        HeartsView(hearts: 2, size: 30)
                        BrokenHeartView(size: 30, spread: 3)
                        BrokenHeartView(size: 30, spread: 7, spin: 18, drop: 6)
                    }
                }
                section("Round timer: normal · urgent · frozen") {
                    HStack(spacing: 24) {
                        RoundTimerView(display: RoundTimerDisplay(timeRemaining: 42.3, elapsed: 17.7))
                        RoundTimerView(display: RoundTimerDisplay(timeRemaining: 7.6, elapsed: 52.4))
                        RoundTimerView(display: RoundTimerDisplay(timeRemaining: 24.2, elapsed: 35.8, freezeRemaining: 2))
                    }
                }
                section("Comic pops") {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            ForEach(ComicWord.hitWords, id: \.self) { word in
                                ComicBurstView(word: word, width: 62)
                            }
                        }
                        HStack(spacing: 4) {
                            ForEach([ComicWord.clank, .boom, .perfect, .miss], id: \.self) { word in
                                ComicBurstView(word: word, width: 62)
                            }
                        }
                    }
                }
                section("SignPanel") {
                    HStack(alignment: .top, spacing: 20) {
                        SignPanel(title: "PAUSED") {
                            VStack(spacing: 10) {
                                Button("Resume") {}.buttonStyle(.candy(.primary))
                                Button("Quit") {}.buttonStyle(.candy(.danger))
                            }
                        }
                        SignPanel {
                            VStack(spacing: 4) {
                                CarnivalText("BEST", size: 16, fill: Theme.mustard)
                                CarnivalText("4,100", size: 30)
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Theme.sky.ignoresSafeArea())
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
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
