import SwiftUI

/// The back of a hole: the dirt mound and the dark opening, drawn behind
/// whatever is in the hole.
struct HoleBackView: View {
    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)
            let line = max(1.5, size.width * 0.018)
            let mound = Path(ellipseIn: rect.insetBy(dx: line / 2, dy: line / 2))
            context.fill(mound, with: .color(Theme.wood))

            let shade = Path(ellipseIn: CGRect(
                x: rect.minX + rect.width * 0.06, y: rect.midY,
                width: rect.width * 0.88, height: rect.height * 0.48
            ))
            context.fill(shade, with: .color(Theme.woodDark.opacity(0.35)))
            context.stroke(mound, with: .color(Theme.outline), lineWidth: line)

            for pebble in HoleBackView.pebbles {
                let pebbleRect = CGRect(
                    x: rect.width * pebble.x, y: rect.height * pebble.y,
                    width: rect.width * pebble.size, height: rect.width * pebble.size * 0.7
                )
                context.fill(Path(ellipseIn: pebbleRect), with: .color(Theme.woodDark))
            }

            let opening = Path(ellipseIn: HoleGeometry.opening(in: rect))
            context.fill(opening, with: .color(Color(Palette.outline.darkened(by: 0.45))))
            let openingRect = HoleGeometry.opening(in: rect)
            let innerWall = Path(ellipseIn: CGRect(
                x: openingRect.minX, y: openingRect.minY,
                width: openingRect.width, height: openingRect.height * 0.55
            ))
            context.fill(innerWall, with: .color(Theme.outline.opacity(0.9)))
            context.stroke(opening, with: .color(Theme.outline), lineWidth: line)
        }
    }

    private static let pebbles: [(x: CGFloat, y: CGFloat, size: CGFloat)] = [
        (0.05, 0.42, 0.035), (0.9, 0.36, 0.03), (0.08, 0.66, 0.025), (0.88, 0.62, 0.035),
    ]
}

/// The front lip of a hole, drawn over the occupant so its body disappears
/// into the ground.
struct HoleFrontView: View {
    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)
            let line = max(1.5, size.width * 0.018)
            let inset = rect.insetBy(dx: line / 2, dy: line / 2)
            let points = HoleGeometry.lipPolygon(in: inset)
            guard !points.isEmpty else { return }
            let lip = HoleGeometry.polygonPath(points)
            context.fill(lip, with: .color(Theme.wood))

            let half = points.count / 2
            var moundEdge = Path()
            moundEdge.addLines(Array(points[..<half]))
            var openingEdge = Path()
            openingEdge.addLines(Array(points[half...]))

            let highlight = openingEdge.offsetBy(dx: 0, dy: line * 1.4)
            context.stroke(highlight, with: .color(Theme.cream.opacity(0.25)), style: StrokeStyle(lineWidth: line, lineCap: .round))
            context.stroke(moundEdge, with: .color(Theme.outline), style: StrokeStyle(lineWidth: line, lineCap: .round))
            context.stroke(openingEdge, with: .color(Theme.outline), style: StrokeStyle(lineWidth: line, lineCap: .round))
        }
    }
}

/// A brown cloud that bursts out of the hole and fades whenever `trigger`
/// changes to a new non-nil value (a new occupant popping up).
struct DirtPuffView: View {
    let trigger: UUID?

    @State private var progress: CGFloat = 1

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            ZStack {
                ForEach(DirtPuffLayout.blobs.indices, id: \.self) { index in
                    let blob = DirtPuffLayout.blobs[index]
                    Circle()
                        .fill(Theme.wood)
                        .overlay { Circle().stroke(Theme.woodDark, lineWidth: max(1, size.width * 0.012)) }
                        .frame(width: size.width * blob.diameter, height: size.width * blob.diameter)
                        .position(x: size.width * blob.x, y: size.height * blob.y)
                        .offset(x: (blob.x - 0.5) * size.width * 0.25 * progress, y: -size.height * 0.2 * progress)
                }
            }
            .scaleEffect(0.5 + 0.6 * progress)
            .opacity(Double(1 - progress))
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _, newTrigger in
            guard newTrigger != nil else { return }
            progress = 0
            withAnimation(.easeOut(duration: 0.4)) {
                progress = 1
            }
        }
    }
}

#Preview("Hole") {
    VStack(spacing: 30) {
        ZStack {
            HoleBackView()
            HoleFrontView()
        }
        .frame(width: 260, height: 260 / HoleGeometry.aspectRatio)
        DirtPuffLayoutPreview()
            .frame(width: 200, height: 90)
    }
    .padding(40)
    .background(Theme.grass)
}

private struct DirtPuffLayoutPreview: View {
    var body: some View {
        GeometryReader { geometry in
            ForEach(DirtPuffLayout.blobs.indices, id: \.self) { index in
                let blob = DirtPuffLayout.blobs[index]
                Circle()
                    .fill(Theme.wood)
                    .frame(width: geometry.size.width * blob.diameter)
                    .position(x: geometry.size.width * blob.x, y: geometry.size.height * blob.y)
            }
        }
    }
}
