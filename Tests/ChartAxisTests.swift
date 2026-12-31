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

    @Test func paceIsFlippedWithRoundSteps() {
        let axis = ChartAxis(.pace, values: [513, 560])
        // Padded by 5 s to 508...565.
        #expect(axis.ticks == [480, 510, 540, 570] || axis.ticks == [495, 525, 555, 585])
        #expect(axis.bottom > axis.top)
        #expect(axis.top <= 508 && axis.bottom >= 565)
        #expect(ChartAxis(.pace, values: [500]).ticks == [495, 510])
        #expect(ChartAxis(.pace, values: [400, 900]).ticks == [300, 600, 900, 1200])
    }
}
