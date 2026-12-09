import SwiftUI

nonisolated enum Palette {
    static let outline = RGBColor(hex: "#3B2314")!
    static let wood = RGBColor(hex: "#A0673A")!
    static let woodDark = RGBColor(hex: "#6F4423")!
    static let grass = RGBColor(hex: "#6A994E")!
    static let grassDark = RGBColor(hex: "#386641")!
    static let tentRed = RGBColor(hex: "#E63946")!
    static let mustard = RGBColor(hex: "#FFB703")!
    static let toyPink = RGBColor(hex: "#FF8FB8")!
    static let toyBlue = RGBColor(hex: "#5EC8F2")!
    static let panIron = RGBColor(hex: "#3A3F47")!
    static let cream = RGBColor(hex: "#FFF3D6")!
    static let sky = RGBColor(hex: "#8ECAE6")!
    static let skyDeep = RGBColor(hex: "#219EBC")!
    static let moleFur = RGBColor(hex: "#9C6B3F")!
    static let moleBelly = RGBColor(hex: "#E8C39E")!
    static let gold = RGBColor(hex: "#FFD23F")!
    static let ice = RGBColor(hex: "#BDE0FE")!
    static let bomb = RGBColor(hex: "#2B2D42")!
    static let nose = RGBColor(hex: "#F28B95")!
    static let helmet = RGBColor(hex: "#6B7F3A")!
    static let goldFur = RGBColor(hex: "#E8A317")!
    static let goldBelly = RGBColor(hex: "#FFE9A6")!
    static let iceFur = RGBColor(hex: "#7FB8E0")!
    static let iceBelly = RGBColor(hex: "#EEF8FF")!
    /// Red for text: tent red is too dark against the outline to read.
    static let warningText = RGBColor(hex: "#FF6B74")!
    /// Wood dark enough for small un-outlined cream text to pass 4.5:1.
    static let woodText = RGBColor(hex: "#855230")!

    static let all: [(name: String, color: RGBColor)] = [
        ("outline", outline), ("wood", wood), ("woodDark", woodDark),
        ("grass", grass), ("grassDark", grassDark), ("tentRed", tentRed),
        ("mustard", mustard), ("cream", cream), ("sky", sky), ("skyDeep", skyDeep),
        ("moleFur", moleFur), ("moleBelly", moleBelly), ("gold", gold),
        ("ice", ice), ("bomb", bomb), ("nose", nose), ("helmet", helmet),
        ("goldFur", goldFur), ("goldBelly", goldBelly),
        ("iceFur", iceFur), ("iceBelly", iceBelly),
    ]
}

extension Color {
    init(_ rgb: RGBColor) {
        self.init(red: rgb.red, green: rgb.green, blue: rgb.blue)
    }
}

enum Theme {
    static let outline = Color(Palette.outline)
    static let wood = Color(Palette.wood)
    static let woodDark = Color(Palette.woodDark)
    static let grass = Color(Palette.grass)
    static let grassDark = Color(Palette.grassDark)
    static let tentRed = Color(Palette.tentRed)
    static let mustard = Color(Palette.mustard)
    static let cream = Color(Palette.cream)
    static let sky = Color(Palette.sky)
    static let skyDeep = Color(Palette.skyDeep)
    static let moleFur = Color(Palette.moleFur)
    static let moleBelly = Color(Palette.moleBelly)
    static let gold = Color(Palette.gold)
    static let ice = Color(Palette.ice)
    static let bomb = Color(Palette.bomb)
    static let nose = Color(Palette.nose)
    static let helmet = Color(Palette.helmet)
    static let warningText = Color(Palette.warningText)
    static let woodText = Color(Palette.woodText)

    /// Flat board background, replaced by the carnival machine in Phase 17.
    static let ground = Color(red: 144 / 255, green: 72 / 255, blue: 0)

    static let outlineWidth: CGFloat = 3
}

extension Font {
    static func carnival(_ size: CGFloat) -> Font {
        .system(size: size, weight: .black, design: .rounded)
    }

    static let carnivalTitle = carnival(56)
    static let carnivalHeadline = carnival(32)
    static let carnivalHUD = carnival(24)
    static let carnivalBody = carnival(18)
    static let carnivalCaption = carnival(13)
}

private struct ThemeSwatchSheet: View {
    private let columns = [GridItem(.adaptive(minimum: 110), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Whack-a-Mole").font(.carnivalTitle)
                Text("Headline 32").font(.carnivalHeadline)
                Text("HUD 24 · 12,345").font(.carnivalHUD.monospacedDigit())
                Text("Body 18 rounded black").font(.carnivalBody)
                Text("CAPTION 13").font(.carnivalCaption)

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(Palette.all, id: \.name) { swatch in
                        VStack(spacing: 4) {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color(swatch.color))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.outline, lineWidth: Theme.outlineWidth))
                                .frame(height: 56)
                            Text(swatch.name).font(.carnivalCaption)
                        }
                    }
                }
            }
            .foregroundStyle(Theme.outline)
            .padding()
        }
        .background(Theme.cream)
    }
}

#Preview("Palette & type") {
    ThemeSwatchSheet()
}
