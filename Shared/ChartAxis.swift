import Foundation

/// The y axis: the value at the bottom of the plot, the one at the top and where the labels go.
struct ChartAxis: Equatable {
    let bottom: Double
    let top: Double
    let ticks: [Double]

    init(_ metric: Metric, values: [Double]) {
        if metric == .pace {
            // Flipped, so that faster is higher. It doesn't start at 0.
            let low = values.min() ?? 0, high = values.max() ?? 0
            let padding = max((high - low) * 0.1, 5)
            func steps(_ step: Double) -> ClosedRange<Int> {
                Int(((low - padding) / step).rounded(.down))...Int(((high + padding) / step).rounded(.up))
            }
            let step = [15.0, 30, 60, 120, 300, 600].first { steps($0).count <= 4 } ?? 3600
            ticks = steps(step).map { Double($0) * step }
            bottom = ticks.last!
            top = ticks.first!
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
