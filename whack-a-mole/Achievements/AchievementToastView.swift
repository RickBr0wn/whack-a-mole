import SwiftUI

/// "Achievement unlocked" sliding down from the top, then away after a beat.
struct AchievementToastView: View {
    let achievement: Achievement
    let onDone: () -> Void

    static let holdDuration: Duration = .seconds(2.6)

    @Environment(\.playSound) private var playSound

    var body: some View {
        HStack(spacing: 12) {
            AchievementMedal(isUnlocked: true, size: 46)
            VStack(alignment: .leading, spacing: 2) {
                CarnivalText("ACHIEVEMENT UNLOCKED", size: 13, fill: Theme.gold)
                CarnivalText(achievement.title.uppercased(), size: 22)
                Text(achievement.detail)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.cream.opacity(0.9))
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background {
            Capsule()
                .fill(Theme.wood)
                .overlay { Capsule().strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
                .background { Capsule().fill(Theme.outline).offset(y: 4) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isStaticText)
        .task(id: achievement) {
            playSound(.starDing, pitch: 1.5)
            try? await Task.sleep(for: Self.holdDuration)
            onDone()
        }
    }
}

#Preview {
    AchievementToastView(achievement: .kingSlayer, onDone: {})
        .padding(40)
        .background(Theme.sky)
}
