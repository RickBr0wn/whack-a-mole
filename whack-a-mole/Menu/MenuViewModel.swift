import Foundation
import Observation

@Observable
@MainActor
final class MenuViewModel {
    private(set) var menu: MenuModel
    let audioManager: AudioManager
    let wallet: Wallet
    private let best: (GameMode) -> Int

    var isSoundOn: Bool { menu.isSoundOn }
    var coins: Int { wallet.coins }
    var classicBest: Int { best(.classic) }
    var endlessBest: Int { best(.endless) }

    init(audioManager: AudioManager, wallet: Wallet? = nil, isSoundOn: Bool = true, best: @escaping (GameMode) -> Int = { _ in 0 }) {
        self.wallet = wallet ?? Wallet()
        self.audioManager = audioManager
        self.best = best
        self.menu = MenuModel(isSoundOn: isSoundOn)
    }

    func bestText(for mode: GameMode) -> String {
        "BEST \(HUDFormatting.score(best(mode)))"
    }

    func playMenuMusic() async {
        await audioManager.setMusic(.menu)
    }

    func toggleSound() async {
        menu.isSoundOn.toggle()
        await audioManager.setMuted(!menu.isSoundOn)
    }
}

extension MenuViewModel {
    static var preview: MenuViewModel {
        let bests: [GameMode: Int] = [.classic: 24_650, .endless: 41_300]
        return MenuViewModel(audioManager: AudioManager(), wallet: Wallet(coins: 1_460), best: { bests[$0] ?? 0 })
    }
}
