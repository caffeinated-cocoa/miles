import Testing

struct ChartAxisTests {
    @Test func startsAtZeroWithWholeSteps() {
        #expect(ChartAxis(.distance, values: [0, 28]).ticks == [10, 20, 30])
        #expect(ChartAxis(.distance, values: [0, 1024]).ticks == [400, 800, 1200])
        #expect(ChartAxis(.elevation, values: [38_210]).ticks == [15_000, 30_000, 45_000])
        #expect(ChartAxis(.distance, values: [4]).ticks == [2, 4])
        #expect(ChartAxis(.distance, values: []).ticks == [1, 2])
        #expect(ChartAxis(.distance, values: [0, 28]).bottom == 0)
    }

    @Test func coversEveryValue() {
        for max in stride(from: 0.5, through: 100_000, by: 37.3) {
            let axis = ChartAxis(.distance, values: [max])
            #expect(axis.top >= max)
            #expect((2...3).contains(axis.ticks.count))
            #expect(axis.ticks.allSatisfy { $0 == $0.rounded() })
        }
    }

    @Test func paceIsFlippedAndStandsOnARoundLabel() {
        // From 7'18" to 8'08".
        let axis = ChartAxis(.pace, values: [488, 438])
        #expect(axis.ticks == [450, 480, 510])
        #expect(axis.ticks.map { Format.axis($0, .pace) } == ["7'30\"", "8'00\"", "8'30\""])
        #expect(axis.bottom == 510)
        #expect(axis.top == 434)
    }

    @Test func paceCoversAtLeastThirtySeconds() {
        #expect(ChartAxis(.pace, values: [500]) == ChartAxis(.pace, values: [500, 500]))
        #expect(ChartAxis(.pace, values: [500]).ticks == [495, 510, 525])
        #expect(ChartAxis(.pace, values: [500]).top == 485)
    }

    @Test func sweepOfPaces() {
        for fastest in stride(from: 240.0, through: 1500, by: 3.7) {
            for spread in [0, 0.4, 3, 9, 17, 24, 25.9, 26, 31, 44, 59, 75, 100, 140, 200, 290, 450, 700, 1500] {
                let slowest = fastest + spread
                let axis = ChartAxis(.pace, values: [slowest, fastest])
                check(axis, .pace)
                #expect(axis.bottom == axis.ticks.last)
                let range = axis.bottom - axis.top
                #expect(range >= 30 - 0.001)
                // Room above the fastest and under the slowest, without wasting too much of the height.
                #expect(fastest - axis.top >= spread * 0.08 - 0.001)
                #expect(axis.bottom - slowest >= max(spread * 0.25, 1) - 0.001)
                if spread >= 26 { #expect(spread / range > 0.35) }
            }
        }
    }

    @Test(arguments: [Metric.distance, .elevation])
    func sweepFromZero(_ metric: Metric) {
        for scale in [1.0, 10, 100, 1000, 10_000] {
            for step in stride(from: 0.0, through: 20, by: 0.01) {
                let highest = step * scale
                let axis = ChartAxis(metric, values: [0, highest])
                check(axis, metric)
                #expect(axis.bottom == 0)
                #expect(axis.top >= highest)
            }
        }
    }

    /// Two or three round, evenly spaced labels inside the plot, no two reading the same.
    private func check(_ axis: ChartAxis, _ metric: Metric, sourceLocation: SourceLocation = #_sourceLocation) {
        let ticks = axis.ticks
        #expect((2...3).contains(ticks.count), sourceLocation: sourceLocation)
        guard ticks.count >= 2 else { return }
        let gap = ticks[1] - ticks[0]
        #expect(gap > 0, sourceLocation: sourceLocation)
        #expect(zip(ticks.dropFirst(), ticks).allSatisfy { $0 - $1 == gap }, sourceLocation: sourceLocation)
        #expect(ticks.allSatisfy { $0 == $0.rounded() }, sourceLocation: sourceLocation)
        if metric == .pace {
            #expect(ticks.allSatisfy { $0.truncatingRemainder(dividingBy: 5) == 0 }, sourceLocation: sourceLocation)
        }
        let plot = min(axis.bottom, axis.top)...max(axis.bottom, axis.top)
        #expect(ticks.allSatisfy(plot.contains), sourceLocation: sourceLocation)
        let labels = ticks.map { Format.axis($0, metric) }
        #expect(Set(labels).count == labels.count, "\(labels)", sourceLocation: sourceLocation)
        // A shortened label is still exact.
        if metric != .pace {
            let read = labels.map { $0.hasSuffix("k") ? Double($0.dropLast())! * 1000 : Double($0)! }
            #expect(zip(read, ticks).allSatisfy { abs($0 - $1) < 0.001 }, "\(labels)", sourceLocation: sourceLocation)
        }
    }
}
