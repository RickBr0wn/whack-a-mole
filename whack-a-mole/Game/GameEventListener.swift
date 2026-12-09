import Foundation

/// Anything that reacts to what happened in the game (audio, haptics, effects,
/// achievements) without the rules knowing it exists.
protocol GameEventListener: AnyObject {
    func handle(_ events: [GameEvent])
}
