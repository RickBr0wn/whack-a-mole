import SwiftUI

/// Every achievement as a medal on the wall: gold once earned, padlocked
/// until then, with what it takes written underneath.
struct AchievementsView: View {
    let viewModel: AchievementsViewModel
    var onBack: () -> Void = {}

    var body: some View {
        VStack(spacing: 10) {
            header
            let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 3)
            ScrollView {
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(viewModel.achievements) { achievement in
                        AchievementBadge(achievement: achievement, isUnlocked: viewModel.isUnlocked(achievement))
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .background { CarnivalBackgroundView().ignoresSafeArea() }
    }

    private var header: some View {
        HStack {
            IconCandyButton(icon: .back, variant: .secondary, diameter: 48, action: onBack)
            Spacer()
            CarnivalText(String(localized: "ACHIEVEMENTS"), size: 34)
            Spacer()
            HStack(spacing: 6) {
                IconView(icon: .trophy, size: 26)
                CarnivalText(viewModel.progressText, size: 22)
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
            .accessibilityLabel("\(viewModel.unlockedCount) of \(viewModel.achievements.count) unlocked")
        }
    }
}

/// One achievement on a small wooden plaque.
struct AchievementBadge: View {
    let achievement: Achievement
    let isUnlocked: Bool

    var body: some View {
        HStack(spacing: 10) {
            AchievementMedal(isUnlocked: isUnlocked, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                CarnivalText(achievement.title.uppercased(), size: 14, fill: isUnlocked ? Theme.gold : Theme.cream.opacity(0.75))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(achievement.detail)
                    .scaledCarnivalFont(11, weight: .bold)
                    .foregroundStyle(Theme.cream.opacity(isUnlocked ? 1 : 0.75))
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, minHeight: 58)
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isUnlocked ? Theme.woodText : Theme.woodDark)
                .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Theme.outline, lineWidth: Theme.outlineWidth) }
                .background { RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.outline).offset(y: 3) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(achievement.title), \(achievement.detail), \(isUnlocked ? String(localized: "unlocked") : String(localized: "locked"))")
    }
}

/// A gold trophy medallion, or a padlocked grey one while still locked.
struct AchievementMedal: View {
    let isUnlocked: Bool
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle()
                .fill(isUnlocked ? Theme.tentRed : Theme.outline.opacity(0.4))
                .overlay { Circle().strokeBorder(Theme.outline, lineWidth: max(2, size * 0.07)) }
            IconView(icon: isUnlocked ? .trophy : .padlock, size: size * 0.62)
                .opacity(isUnlocked ? 1 : 0.8)
        }
        .frame(width: size, height: size)
    }
}

#Preview {
    AchievementsView(viewModel: .preview)
}
