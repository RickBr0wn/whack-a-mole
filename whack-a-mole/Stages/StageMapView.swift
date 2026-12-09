import SwiftUI

/// Classic's ten stages as signposts along a dotted trail across the fairground.
struct StageMapView: View {
    let viewModel: StageMapViewModel
    var onPlay: (Int) -> Void = { _ in }
    var onBack: () -> Void = {}

    var body: some View {
        VStack(spacing: 4) {
            header
            GeometryReader { geometry in
                let points = StageMapLayout.points(count: viewModel.stages.count, in: geometry.size, inset: 46)
                ZStack {
                    trail(through: points)
                    ForEach(Array(viewModel.stages.enumerated()), id: \.element.id) { index, stage in
                        StageSignpost(
                            number: stage.number,
                            stars: viewModel.stars(for: stage.number),
                            isUnlocked: viewModel.isUnlocked(stage.number),
                            isCurrent: stage.number == viewModel.currentStage,
                            isBoss: viewModel.isBossStage(stage.number)
                        ) {
                            onPlay(stage.number)
                        }
                        .accessibilityLabel(viewModel.accessibilityLabel(for: stage.number))
                        .position(points[index])
                    }
                }
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .background { CarnivalBackgroundView().ignoresSafeArea() }
    }

    private var header: some View {
        HStack {
            IconCandyButton(icon: .back, variant: .secondary, diameter: 48, action: onBack)
            Spacer()
            CarnivalText(String(localized: "CLASSIC"), size: 34)
            Spacer()
            HStack(spacing: 6) {
                IconView(icon: .star, size: 24)
                CarnivalText(viewModel.starsText, size: 22)
                    .monospacedDigit()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background {
                Capsule()
                    .fill(Theme.wood)
                    .overlay { Capsule().strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(viewModel.starsText) stars")
        }
    }

    private func trail(through points: [CGPoint]) -> some View {
        Path { path in
            guard let first = points.first else { return }
            path.move(to: first)
            for (previous, point) in zip(points, points.dropFirst()) {
                let midX = (previous.x + point.x) / 2
                path.addCurve(to: point, control1: CGPoint(x: midX, y: previous.y), control2: CGPoint(x: midX, y: point.y))
            }
        }
        .stroke(Theme.cream.opacity(0.9), style: StrokeStyle(lineWidth: 7, lineCap: .round, dash: [2, 16]))
        .shadow(color: Theme.outline.opacity(0.5), radius: 0, y: 2)
        .accessibilityHidden(true)
    }
}

/// A stage's wooden sign on a post, with the stars earned beneath it.
private struct StageSignpost: View {
    let number: Int
    let stars: Int
    let isUnlocked: Bool
    let isCurrent: Bool
    let isBoss: Bool
    let action: () -> Void

    @State private var bounce = false

    var body: some View {
        Button {
            if isUnlocked { action() }
        } label: {
            VStack(spacing: 2) {
                sign
                    .offset(y: isCurrent && bounce ? -5 : 0)
                post
                starRow
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isUnlocked ? [] : .isStaticText)
        .onAppear {
            guard isCurrent else { return }
            withAnimation(.easeInOut(duration: 0.55).repeatForever()) { bounce = true }
        }
    }

    private var sign: some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return ZStack {
            shape.fill(isUnlocked ? Theme.wood : Theme.woodDark)
            shape.strokeBorder(isCurrent ? Theme.gold : Theme.outline, lineWidth: isCurrent ? 4 : Theme.outlineWidth)
            if isUnlocked {
                CarnivalText("\(number)", size: 30)
            } else {
                IconView(icon: .padlock, size: 30)
            }
        }
        .frame(width: 60, height: 52)
        .background { shape.fill(Theme.outline).offset(y: 4) }
        .overlay(alignment: .top) {
            if isBoss {
                CrownShape()
                    .fill(Theme.gold)
                    .overlay { CrownShape().stroke(Theme.outline, style: StrokeStyle(lineWidth: 2.5, lineJoin: .round)) }
                    .frame(width: 34, height: 22)
                    .offset(y: -16)
            }
        }
    }

    private var post: some View {
        Rectangle()
            .fill(Theme.woodDark)
            .overlay { Rectangle().strokeBorder(Theme.outline, lineWidth: 2) }
            .frame(width: 10, height: 12)
    }

    private var starRow: some View {
        HStack(spacing: 1) {
            ForEach(0..<3, id: \.self) { index in
                IconView(icon: index < stars ? .star : .starEmpty, size: 17)
            }
        }
        .opacity(isUnlocked ? 1 : 0.45)
    }
}

#Preview {
    StageMapView(viewModel: .preview)
}
