import Foundation

/// SplitMix64: a tiny, fast generator whose entire state is one `UInt64`, so a
/// seed fully determines every value it produces. Used wherever gameplay must be
/// reproducible (tests, Daily Challenge, debug seeds).
nonisolated struct SeededGenerator: RandomNumberGenerator, Equatable, Sendable {
    private(set) var state: UInt64

    init(seed: UInt64) {
        self.state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }
}

nonisolated extension SeededGenerator {
    static func randomlySeeded() -> SeededGenerator {
        SeededGenerator(seed: UInt64.random(in: .min ... .max))
    }
}
