import Foundation

/// The y axis: the value at the bottom of the plot, the one at the top and where the labels go.
struct ChartAxis: Equatable {
    let bottom: Double
    let top: Double
    let ticks: [Double]

    init(_ metric: Metric, values: [Double]) {
        if metric == .pace {
            // Flipped, so that faster is higher. It doesn't start at 0, and fits the values with a
            // little room, but covers at least 30 seconds so that a tiny change doesn't look big.
            let low = values.min() ?? 0, high = values.max() ?? 0
            let range = max((high - low) * 1.16, 30)
            top = (low + high - range) / 2
            bottom = top + range
            // Labels stay a little inside the plot. The smallest step with no more than three of
            // them always has at least two.
            let first = top + range * 0.05, last = bottom - range * 0.05
            func steps(_ step: Double) -> [Double] {
                stride(from: (first / step).rounded(.up) * step, through: last, by: step).map { $0 }
            }
            ticks = [10.0, 15, 20, 30, 60, 120, 180, 240, 300, 600, 900, 1200, 1800]
                .lazy.map(steps).first { $0.count <= 3 } ?? steps(3600)
        } else {
            // Up to three whole-number steps above 0.
            let third = max(values.max() ?? 0, 3) / 3
            let magnitude = pow(10, floor(log10(third)))
            let step = [1, 1.5, 2, 2.5, 3, 4, 5, 6, 8, 10].map { $0 * magnitude }
                .first { $0 >= third && $0 == $0.rounded() } ?? third.rounded(.up)
            let count = max(Int(((values.max() ?? 0) / step).rounded(.up)), 2)
            ticks = (1...count).map { Double($0) * step }
            bottom = 0
            top = ticks.last!
        }
    }
}
