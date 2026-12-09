import SwiftUI

/// Plays particle bursts over the board for each new `BoardEffect`.
struct EffectsLayer: View {
    let log: BoardEffectLog
    let layout: BoardLayout
    let container: CGSize

    @State private var system = ParticleSystem()
    @State private var lastPlayedID: Int?
    @State private var clockStart = Date.now

    var body: some View {
        TimelineView(.animation(paused: system.isEmpty)) { timeline in
            let now = timeline.date.timeIntervalSince(clockStart)
            Canvas { context, _ in
                for particle in system.liveParticles(at: now) {
                    draw(particle, at: now, in: &context)
                }
            }
        }
        .frame(width: container.width, height: container.height)
        .allowsHitTesting(false)
        .onChange(of: log) { _, newLog in
            play(newLog)
        }
        .task(id: lastPlayedID) {
            try? await Task.sleep(for: .seconds(1))
            system.prune(at: Date.now.timeIntervalSince(clockStart))
        }
    }

    private func play(_ log: BoardEffectLog) {
        let now = Date.now.timeIntervalSince(clockStart)
        let scale = layout.cellWidth / 120
        for effect in log.effects(after: lastPlayedID) {
            let hole = layout.strikePoint(column: effect.position.column, row: effect.position.row, touch: nil, in: container)
            let origin = effect.burst == .miss ? hole : CGPoint(x: hole.x, y: hole.y - layout.cellWidth * 0.2)
            system.emit(effect.burst, at: origin, time: now, scale: scale)
            lastPlayedID = effect.id
        }
        system.prune(at: now)
    }

    private func draw(_ particle: Particle, at time: TimeInterval, in context: inout GraphicsContext) {
        let state = particle.state(at: time)
        let size = particle.size * state.scale
        var local = context
        local.opacity = state.opacity
        local.translateBy(x: state.position.x, y: state.position.y)
        local.rotate(by: .radians(state.rotation))
        let rect = CGRect(x: -size / 2, y: -size / 2, width: size, height: size)
        switch particle.kind {
        case .star:
            let star = StarShape().path(in: rect)
            local.fill(star, with: .color([Theme.gold, Theme.mustard, Theme.cream][particle.tint]))
            local.stroke(star, with: .color(Theme.outline), lineWidth: max(1, size * 0.08))
        case .dirt:
            let chunk = Path(roundedRect: rect, cornerRadius: size * 0.3)
            local.fill(chunk, with: .color([Theme.wood, Theme.woodDark, Theme.moleFur][particle.tint]))
            local.stroke(chunk, with: .color(Theme.outline), lineWidth: max(1, size * 0.12))
        case .dust:
            local.fill(Path(ellipseIn: rect), with: .color(Theme.cream.opacity(0.7)))
        }
    }
}
