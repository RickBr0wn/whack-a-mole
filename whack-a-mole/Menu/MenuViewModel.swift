import Foundation
import Observation

@Observable
@MainActor
final class MenuViewModel {
    private(set) var menu: MenuModel
    let audioManager: AudioManager
    let scoreViewModel: ScoreViewModel

    var isSoundOn: Bool { menu.isSoundOn }
    var highScore: Int { scoreViewModel.highScore }
    var coins: Int { wallet.coins }
    let wallet: Wallet

    init(audioManager: AudioManager, scoreViewModel: ScoreViewModel, wallet: Wallet? = nil, isSoundOn: Bool = true) {
        self.wallet = wallet ?? Wallet()
        self.audioManager = audioManager
        self.scoreViewModel = scoreViewModel
        self.menu = MenuModel(isSoundOn: isSoundOn)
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
        MenuViewModel(audioManager: AudioManager(), scoreViewModel: .preview, wallet: Wallet(coins: 1_460))
    }
}
