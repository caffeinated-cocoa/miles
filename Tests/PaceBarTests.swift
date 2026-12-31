import Foundation
import Testing

struct PaceBarTests {
    @Test func eachMonthIsItsOwnAverage() {
        let runs = [
            run(date(2025, 1, 10), 4, 0, 2000), run(date(2025, 8, 1), 5, 0, 2250),
            // 2 mi at 600 and 6 mi at 480 is 510, not the 540 average of the two paces.
            run(date(2026, 1, 1), 2, 0, 1200), run(date(2026, 1, 31), 6, 0, 2880),
            run(date(2026, 2, 1), 5, 0, 2500), run(date(2026, 2, 2), 0, 0, 900),
        ]
        let bars = PaceBar.bars(.year, runs: runs, now: date(2026, 3, 15), calendar: la)
        #expect(bars.count == 12)
        #expect(bars.map(\.value) == [510, 500] + Array(repeating: nil, count: 10))
        #expect(bars[0].previous == 500)
        #expect(bars[7].previous == 450)
        #expect(bars.compactMap(\.previous).count == 2)
    }

    @Test func aMonthHasSevenDayBars() {
        let runs = [run(date(2026, 11, 30), 5, 0, 2500), run(date(2026, 12, 7), 5, 0, 2400),
                    run(date(2026, 12, 8), 5, 0, 2300), run(date(2026, 12, 31), 5, 0, 2200)]
        let bars = PaceBar.bars(.month, runs: runs, now: date(2026, 12, 31, 20), calendar: la)
        #expect(bars.map(\.value) == [480, 460, nil, nil, 440])
        #expect(bars.map(\.previous) == [nil, nil, nil, nil, 500])
    }

    @Test(arguments: Span.allCases) func barsCoverThePeriodAndAddUpToTheHeadline(span: Span) {
        let now = date(2026, 6, 15)
        let runs = DemoRuns.make(now: now, calendar: la)
        let period = Periods(span, now: now, calendar: la).current
        let bars = PaceBar.bars(span, runs: runs, now: now, calendar: la)
        #expect(bars.first?.dates.lowerBound == period.lowerBound)
        #expect(bars.last?.dates.upperBound == period.upperBound)
        #expect(zip(bars, bars.dropFirst()).allSatisfy { $0.dates.upperBound == $1.dates.lowerBound })
        let miles = bars.map { bar in runs.filter { bar.dates.contains($0.start) }.reduce(0) { $0 + $1.miles } }
        let seconds = zip(bars, miles).reduce(0) { $0 + ($1.0.value ?? 0) * $1.1 }
        #expect(abs(seconds / miles.reduce(0, +) - stat(.pace, span, runs, now).value!) < 0.001)
    }
}
