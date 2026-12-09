import Foundation

nonisolated extension String {
    /// "TIME'S UP!" → "Time's up!" so VoiceOver reads a shouted title as a
    /// sentence. Leading punctuation such as Spanish "¡" is skipped.
    var sentenceCased: String {
        let lowered = lowercased(with: .current)
        guard let first = lowered.firstIndex(where: \.isLetter) else { return lowered }
        return lowered.prefix(upTo: first) + String(lowered[first]).uppercased(with: .current) + lowered.suffix(from: lowered.index(after: first))
    }
}
