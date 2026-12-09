import SwiftUI

/// The fairground behind the machine: sky, drifting clouds, rolling hills,
/// striped tents on the horizon, bunting across the top and grass in front.
struct CarnivalBackgroundView: View {
    @State private var startedAt = Date.now

    private static let clouds: [(startX: CGFloat, y: CGFloat, scale: CGFloat, speed: CGFloat)] = [
        (0.05, 0.12, 1.0, 9), (0.42, 0.06, 0.7, 6), (0.7, 0.2, 0.85, 7.5), (0.9, 0.08, 0.6, 5),
    ]

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let horizon = size.height * 0.62
            ZStack(alignment: .topLeading) {
                LinearGradient(
                    colors: [Theme.skyDeep.opacity(0.85), Theme.sky, Theme.cream.opacity(0.9)],
                    startPoint: .top,
                    endPoint: UnitPoint(x: 0.5, y: 0.65)
                )

                let sun = size.height * 0.22
                ZStack {
                    Circle()
                        .fill(RadialGradient(colors: [Theme.gold.opacity(0.6), Theme.gold.opacity(0)], center: .center, startRadius: sun * 0.4, endRadius: sun * 0.5 + 30))
                        .frame(width: sun + 60, height: sun + 60)
                    Circle()
                        .fill(Theme.gold.opacity(0.9))
                        .frame(width: sun)
                }
                .position(x: size.width * 0.12, y: size.height * 0.2)

                TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
                    let elapsed = timeline.date.timeIntervalSince(startedAt)
                    ForEach(Self.clouds.indices, id: \.self) { index in
                        let cloud = Self.clouds[index]
                        let cloudWidth = size.height * 0.36 * cloud.scale
                        CloudShape()
                            .fill(.white.opacity(0.92))
                            .overlay { CloudShape().stroke(Theme.skyDeep.opacity(0.25), lineWidth: 2) }
                            .frame(width: cloudWidth, height: cloudWidth * 0.5)
                            .position(
                                x: CloudDrift.x(
                                    at: elapsed,
                                    startX: size.width * cloud.startX,
                                    speed: cloud.speed,
                                    sceneWidth: size.width,
                                    cloudWidth: cloudWidth
                                ),
                                y: size.height * cloud.y
                            )
                    }
                }

                HillsShape(baseline: 0.0)
                    .fill(Theme.grassDark.opacity(0.55))
                    .frame(height: size.height * 0.22)
                    .offset(y: horizon - size.height * 0.16)

                tents(size: size, horizon: horizon)

                Rectangle()
                    .fill(LinearGradient(colors: [Theme.grass, Theme.grassDark], startPoint: .top, endPoint: .bottom))
                    .overlay(alignment: .top) {
                        Rectangle().fill(Theme.outline.opacity(0.5)).frame(height: 2)
                    }
                    .frame(height: size.height - horizon)
                    .offset(y: horizon)

                bunting(width: size.width, height: size.height)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func tents(size: CGSize, horizon: CGFloat) -> some View {
        let tents: [(x: CGFloat, scale: CGFloat, stripe: Color)] = [
            (0.08, 0.9, Theme.tentRed), (0.22, 0.65, Theme.skyDeep), (0.8, 0.75, Theme.mustard), (0.93, 1.0, Theme.tentRed),
        ]
        return ForEach(tents.indices, id: \.self) { index in
            let tent = tents[index]
            let tentHeight = size.height * 0.26 * tent.scale
            TentView(stripe: tent.stripe)
                .frame(width: tentHeight * 0.9, height: tentHeight)
                .position(x: size.width * tent.x, y: horizon - tentHeight / 2 + 2)
        }
    }

    private func bunting(width: CGFloat, height: CGFloat) -> some View {
        let sag = height * 0.08
        let flags = BuntingLayout.flags(width: width, sag: sag, count: 18)
        let colours = [Theme.tentRed, Theme.mustard, Theme.skyDeep, Theme.cream]
        return ZStack(alignment: .topLeading) {
            Path { path in
                path.move(to: .zero)
                path.addQuadCurve(to: CGPoint(x: width, y: 0), control: CGPoint(x: width / 2, y: sag * 2))
            }
            .stroke(Theme.outline, lineWidth: 2)
            ForEach(flags.indices, id: \.self) { index in
                let flag = flags[index]
                PennantShape()
                    .fill(colours[index % colours.count])
                    .overlay { PennantShape().stroke(Theme.outline, lineWidth: 1.5) }
                    .frame(width: 20, height: 26)
                    .rotationEffect(.radians(flag.angle), anchor: .top)
                    .position(x: flag.x, y: flag.y + 13)
            }
        }
    }
}

private struct TentView: View {
    let stripe: Color

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            ZStack(alignment: .top) {
                Rectangle()
                    .fill(Theme.cream)
                    .overlay {
                        HStack(spacing: 0) {
                            ForEach(0..<5, id: \.self) { index in
                                Rectangle().fill(index.isMultiple(of: 2) ? stripe : .clear)
                            }
                        }
                    }
                    .overlay { Rectangle().stroke(Theme.outline, lineWidth: 2) }
                    .frame(width: width * 0.86, height: height * 0.48)
                    .offset(y: height * 0.52)
                TentRoofShape()
                    .fill(stripe)
                    .overlay { TentRoofShape().stroke(Theme.outline, lineWidth: 2) }
                    .frame(width: width, height: height * 0.56)
                    .offset(y: height * 0.06)
                PennantShape()
                    .fill(Theme.mustard)
                    .rotationEffect(.degrees(-90))
                    .frame(width: width * 0.12, height: width * 0.18)
                    .offset(x: width * 0.08, y: -height * 0.02)
            }
            .frame(width: width, height: height, alignment: .top)
        }
        .opacity(0.9)
    }
}

/// Overlapping puffs merged into one outline, so the fill has no seams and the
/// stroke traces only the cloud's silhouette.
struct CloudShape: Shape {
    func path(in rect: CGRect) -> Path {
        let puffs: [(CGFloat, CGFloat, CGFloat)] = [(0.22, 0.6, 0.2), (0.42, 0.42, 0.27), (0.64, 0.46, 0.24), (0.81, 0.64, 0.17)]
        var outline = Path(roundedRect: CGRect(
            x: rect.minX + rect.width * 0.08,
            y: rect.minY + rect.height * 0.55,
            width: rect.width * 0.84,
            height: rect.height * 0.42
        ), cornerRadius: rect.height * 0.21)
        for (x, y, radius) in puffs {
            let puff = Path(ellipseIn: CGRect(
                x: rect.minX + rect.width * (x - radius),
                y: rect.minY + rect.height * y - rect.width * radius,
                width: rect.width * radius * 2,
                height: rect.width * radius * 2
            ))
            outline = outline.union(puff)
        }
        return outline
    }
}

struct HillsShape: Shape {
    var baseline: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.5))
        path.addCurve(
            to: CGPoint(x: rect.minX + rect.width * 0.45, y: rect.minY + rect.height * 0.45),
            control1: CGPoint(x: rect.minX + rect.width * 0.15, y: rect.minY - rect.height * 0.1),
            control2: CGPoint(x: rect.minX + rect.width * 0.3, y: rect.minY + rect.height * 0.1)
        )
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.35),
            control1: CGPoint(x: rect.minX + rect.width * 0.62, y: rect.minY + rect.height * 0.8),
            control2: CGPoint(x: rect.minX + rect.width * 0.8, y: rect.minY - rect.height * 0.15)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct TentRoofShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY), control: CGPoint(x: rect.midX + rect.width * 0.18, y: rect.midY))
        path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY), control: CGPoint(x: rect.midX, y: rect.maxY - rect.height * 0.12))
        path.addQuadCurve(to: CGPoint(x: rect.midX, y: rect.minY), control: CGPoint(x: rect.midX - rect.width * 0.18, y: rect.midY))
        path.closeSubpath()
        return path
    }
}

/// A triangular flag hanging point-down from its top edge.
struct PennantShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

#Preview {
    CarnivalBackgroundView()
}
