import Foundation

/// The y axis: the value at the bottom of the plot, the one at the top and where the labels go.
struct ChartAxis: Equatable {
    let bottom: Double
    let top: Double
    let ticks: [Double]

    init(_ metric: Metric, values: [Double]) {
        if metric == .pace {
            // Flipped, so that faster is higher. It doesn't start at 0, so the bottom is a round pace with
            // a label. It leaves room for the slowest bar to stand on, and covers at least 30 seconds so
            // that a tiny change doesn't look big.
            let low = values.min() ?? 0, high = values.max() ?? 0, spread = high - low
            let spare = max(30 - spread * 1.33, 0) / 2
            let fastest = low - spread * 0.08 - spare, slowest = high + spread * 0.25 + spare
            // The smallest step with no more than three labels always has at least two.
            func steps(_ step: Double) -> [Double] {
                stride(from: (slowest / step).rounded(.up) * step, through: fastest, by: -step).reversed()
            }
            ticks = [10.0, 15, 20, 30, 60, 120, 180, 240, 300, 600, 900, 1200, 1800]
                .lazy.map(steps).first { $0.count <= 3 } ?? steps(3600)
            bottom = ticks.last!
            top = fastest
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
