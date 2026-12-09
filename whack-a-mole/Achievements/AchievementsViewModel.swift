import Foundation
import Observation

@Observable
@MainActor
final class AchievementsViewModel {
    private let profile: () -> Profile

    init(profile: @escaping () -> Profile) {
        self.profile = profile
    }

    var achievements: [Achievement] { Achievement.allCases }

    func isUnlocked(_ achievement: Achievement) -> Bool {
        profile().hasUnlocked(achievement)
    }

    var unlockedCount: Int { achievements.filter(isUnlocked).count }

    var progressText: String { "\(unlockedCount)/\(achievements.count)" }
}

extension AchievementsViewModel {
    static var preview: AchievementsViewModel {
        var profile = Profile()
        profile.unlock([.firstWhack, .feverPitch, .kingSlayer, .untouchable, .regular])
        return AchievementsViewModel(profile: { profile })
    }
}
