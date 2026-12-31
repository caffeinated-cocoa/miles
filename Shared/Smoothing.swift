import Foundation

/// Softens the drawn lines. Headlines and percent changes never come from here.
enum Smoothing {
    /// Resamples a line at even time steps and applies a Gaussian of `width` seconds,
    /// capped for short lines. Both ends keep their exact values, and a line that
    /// never decreases still doesn't.
    static func smooth(_ points: [LinePoint], width: TimeInterval) -> [LinePoint] {
        guard let first = points.first, let last = points.last else { return points }
        let length = last.date.timeIntervalSince(first.date)
        guard length > 0, width > 0 else { return points }

        let sigma = min(width, length / 8)
        let count = Int((length / (sigma / 5)).rounded(.up))
        let step = length / Double(count)
        let dates = (0...count).map { $0 == count ? last.date : first.date.addingTimeInterval(Double($0) * step) }
        let values = resample(points, at: dates)

        // Beyond each end the line is mirrored through its endpoint, which holds the end in place.
        func value(_ index: Int) -> Double {
            if index < 0 { return 2 * first.value - values[-index] }
            if index > count { return 2 * last.value - values[2 * count - index] }
            return values[index]
        }
        let reach = Int((3 * sigma / step).rounded(.up))
        let weights = (-reach...reach).map { exp(-0.5 * pow(Double($0) * step / sigma, 2)) }
        let total = weights.reduce(0, +)

        return dates.enumerated().map { index, date in
            if index == 0 { return first }
            if index == count { return last }
            var sum = 0.0
            for (offset, weight) in zip(-reach...reach, weights) {
                sum += weight * value(index + offset)
            }
            return LinePoint(date: date, value: sum / total)
        }
    }

    /// Values along the straight segments between points, at ascending dates.
    private static func resample(_ points: [LinePoint], at dates: [Date]) -> [Double] {
        var next = 1
        return dates.map { date in
            while next < points.count - 1 && points[next].date < date { next += 1 }
            let a = points[next - 1], b = points[next]
            let fraction = date.timeIntervalSince(a.date) / b.date.timeIntervalSince(a.date)
            return a.value + (b.value - a.value) * min(max(fraction, 0), 1)
        }
    }
}

extension Span {
    /// How far the drawn lines are smoothed.
    var smoothingWidth: TimeInterval {
        (self == .month ? 2 : 10) * 86_400
    }
}
