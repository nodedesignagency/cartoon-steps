import Foundation

/// A place, or a direction, in the drawing's points: 393 by 852, y down.
typealias Vec = SIMD2<Double>

extension SIMD2 where Scalar == Double {
    var length: Double { (x * x + y * y).squareRoot() }

    func turned(by angle: Double) -> SIMD2<Double> {
        let c = cos(angle), s = sin(angle)
        return SIMD2(x * c - y * s, x * s + y * c)
    }
}

func mix(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
func mix(_ a: Vec, _ b: Vec, _ t: Double) -> Vec { a + (b - a) * t }
func clamp(_ x: Double, _ low: Double = 0, _ high: Double = 1) -> Double { min(high, max(low, x)) }

/// Fast, then slow: for what arrives.
func easeOut(_ t: Double) -> Double { 1 - pow(1 - clamp(t), 3) }

/// Slow, fast, slow: for what goes from one place to another.
func smooth(_ t: Double) -> Double {
    let t = clamp(t)
    return t * t * (3 - 2 * t)
}

/// A pull that gets heavier, and never passes `limit`.
func rubber(_ x: Double, limit: Double) -> Double { limit * tanh(x / limit) }

/// The same numbers every time, so the preview and the phone agree.
struct Dice {
    private var state: UInt64

    init(_ seed: UInt64) { state = seed }

    mutating func roll(_ range: ClosedRange<Double> = 0...1) -> Double {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        z ^= z >> 31
        return mix(range.lowerBound, range.upperBound, Double(z >> 11) / Double(1 << 53))
    }
}
