import Foundation

/// Status RNG yang diserialisasi ke dalam snapshot auto-save.
struct RNGState: Codable, Equatable, Sendable {
    var seed: UInt64
    var stepCount: UInt64

    init(seed: UInt64, stepCount: UInt64 = 0) {
        self.seed = seed
        self.stepCount = stepCount
    }
}

/// PRNG deterministik berbasis SplitMix64 dengan pelacakan `seed` dan `stepCount`.
/// Memungkinkan hasil acak yang identik saat permainan dimuat ulang (interrupt-safe).
struct DeterministicRNG: Sendable {
    private(set) var seed: UInt64
    private(set) var stepCount: UInt64
    private var internalState: UInt64

    var state: RNGState {
        RNGState(seed: seed, stepCount: stepCount)
    }

    init(seed: UInt64, stepCount: UInt64 = 0) {
        self.seed = seed
        self.stepCount = stepCount
        self.internalState = seed &+ (stepCount &* 0x9E3779B97F4A7C15)
    }

    init(state: RNGState) {
        self.init(seed: state.seed, stepCount: state.stepCount)
    }

    /// Menghasilkan nilai UInt64 berikutnya menggunakan algoritma SplitMix64.
    mutating func nextUInt64() -> UInt64 {
        stepCount &+= 1
        internalState &+= 0x9E3779B97F4A7C15
        var z = internalState
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    /// Menghasilkan bilangan desimal pada rentang [0.0, 1.0).
    mutating func nextDouble() -> Double {
        let value = nextUInt64() >> 11
        return Double(value) * (1.0 / 9007199254740992.0) // 2^53
    }

    /// Menghasilkan bilangan bulat inklusif pada rentang tertutup `range`.
    mutating func nextInt(in range: ClosedRange<Int>) -> Int {
        let span = UInt64(range.upperBound - range.lowerBound) &+ 1
        let value = nextUInt64() % span
        return range.lowerBound + Int(value)
    }

    /// Memilih indeks secara berbobot dari array bobot positif.
    mutating func pickWeightedIndex(weights: [Int]) -> Int {
        let total = weights.reduce(0) { $0 + max(0, $1) }
        precondition(total > 0, "Total bobot harus lebih besar dari 0")
        let roll = Int(nextUInt64() % UInt64(total))
        var cumulative = 0
        for (index, weight) in weights.enumerated() where weight > 0 {
            cumulative += weight
            if roll < cumulative {
                return index
            }
        }
        return weights.count - 1
    }

    /// Memilih satu elemen dari array non-kosong.
    mutating func pickElement<T>(from items: [T]) -> T {
        precondition(!items.isEmpty, "Array tidak boleh kosong")
        let index = nextInt(in: 0...(items.count - 1))
        return items[index]
    }
}
