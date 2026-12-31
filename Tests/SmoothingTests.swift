import Foundation
import Testing

struct SmoothingTests {
    let day = 86_400.0

    func line(_ pairs: [(Double, Double)]) -> [LinePoint] {
        pairs.map { LinePoint(date: date(2026, 1, 1, 0).addingTimeInterval($0.0 * day), value: $0.1) }
    }

    /// Uneven gaps and jumps, rising or wandering.
    func random(_ generator: inout SeededGenerator, rising: Bool) -> [LinePoint] {
        var time = 0.0, value = 0.0
        return line((0..<Int.random(in: 2...120, using: &generator)).map { _ in
            time += .random(in: 0.05...9, using: &generator)
            value = rising ? value + .random(in: 0...20, using: &generator) : .random(in: 420...660, using: &generator)
            return (time, value)
        })
    }

    @Test(arguments: [true, false]) func keepsEndsAndRange(rising: Bool) {
        var generator = SeededGenerator(state: 7)
        for _ in 0..<300 {
            let raw = random(&generator, rising: rising)
            for days in [2.0, 10, 40] {
                let smooth = Smoothing.smooth(raw, width: days * day)
                #expect(smooth.first == raw.first)
                #expect(smooth.last == raw.last)
                let low = raw.map(\.value).min()!, high = raw.map(\.value).max()!
                #expect(smooth.allSatisfy { $0.value >= low - 1e-9 && $0.value <= high + 1e-9 })
                #expect(zip(smooth, smooth.dropFirst()).allSatisfy { $0.date < $1.date })
                if rising {
                    #expect(zip(smooth, smooth.dropFirst()).allSatisfy { $1.value >= $0.value - 1e-9 })
                }
            }
        }
    }

    @Test func samplesEvenly() {
        let smooth = Smoothing.smooth(line([(0, 0), (1, 5), (30, 6), (100, 40)]), width: 10 * day)
        let steps = zip(smooth, smooth.dropFirst()).map { $1.date.timeIntervalSince($0.date) }
        #expect(steps.allSatisfy { close($0, steps[0], 1e-3) })
    }

    @Test func leavesAStraightLineStraight() {
        let smooth = Smoothing.smooth(line([(0, 0), (100, 200)]), width: 10 * day)
        let start = date(2026, 1, 1, 0)
        #expect(smooth.allSatisfy { close($0.value, 2 * $0.date.timeIntervalSince(start) / day, 1e-6) })
    }

    @Test func softensAStep() {
        let raw = line([(0, 0), (49, 0), (50, 100), (100, 100)])
        let smooth = Smoothing.smooth(raw, width: 10 * day)
        // No sample rises by more than a fraction of the jump.
        #expect(zip(smooth, smooth.dropFirst()).allSatisfy { $1.value - $0.value < 10 })
    }

    @Test func capsTheWidthOfShortLines() {
        // Two days into January, ten days of smoothing would flatten everything into a straight line.
        let raw = line([(0, 0), (0.3, 8), (2, 8)])
        let smooth = Smoothing.smooth(raw, width: 10 * day)
        #expect(smooth == Smoothing.smooth(raw, width: 0.25 * day))
        #expect(smooth[smooth.count / 2].value > 6)
    }

    @Test func tooShortToSmooth() {
        #expect(Smoothing.smooth([], width: day).isEmpty)
        let one = line([(3, 4)])
        #expect(Smoothing.smooth(one, width: day) == one)
    }
}
