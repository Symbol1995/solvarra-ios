import Foundation

/// Deterministic SplitMix64 PRNG matching Android Core Rand.kt.
public struct Rand {
    public var seed: UInt64

    public init(seed: UInt64) {
        self.seed = seed
    }

    public mutating func nextUInt64() -> UInt64 {
        seed &+= 0x9E3779B97F4A7C15
        var z = seed
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    /// [0, 1)
    public mutating func d() -> Double {
        Double(nextUInt64() >> 11) * (1.0 / Double(1 as UInt64 << 53))
    }

    public mutating func i(_ n: Int) -> Int {
        guard n > 0 else { return 0 }
        return min(max(0, Int(d() * Double(n))), n - 1)
    }

    public mutating func chance(_ p: Double) -> Bool {
        d() < p
    }

    public mutating func weighted(_ w: [Int]) -> Int {
        let total = w.reduce(0, +)
        guard total > 0 else { return 0 }
        var x = i(total)
        for k in w.indices {
            if x < w[k] { return k }
            x -= w[k]
        }
        return w.count - 1
    }
}
