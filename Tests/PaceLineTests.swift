import Foundation
import Testing

/// The pace line, steadied by the period's own opening runs.
struct PaceLineTests {
    let now = date(2026, 6, 15)
    /// The plan's example: two runs in the first 30 days, then one in March.
    let example = [
        run(date(2026, 1, 5), 5, 0, 3000),
        run(date(2026, 1, 20), 5, 0, 2500),
        run(date(2026, 3, 5), 10, 0, 5000),
    ]

    func line(_ runs: [Run], _ span: Span = .year) -> [LinePoint] {
        stat(.pace, span, runs, now).current
    }

    @Test func planExample() {
        let points = line(example)
        #expect(points.map(\.date) == [date(2026, 1, 1, 0)] + example.map(\.start) + [now])
        #expect(points.map(\.value) == [550, 575, 550, 525, 525])
    }

    @Test func singleRunIsFlat() {
        #expect(line([example[0]]).map(\.value) == [600, 600, 600])
        // Just after the first run of a year.
        let first = run(date(2027, 1, 1, 7), 5, 0, 3000)
        #expect(stat(.pace, .year, [first], date(2027, 1, 1)).current.map(\.value) == [600, 600, 600])
    }

    @Test func runsBeforeThePeriodChangeNothing() {
        let december = run(date(2025, 12, 31), 10, 0, 4000)
        #expect(line([december] + example) == line(example))
    }

    @Test func lateFirstRunStartsTheLine() {
        // 30 days after January 1 is January 31.
        let inTime = run(date(2026, 1, 30), 5, 0, 3000)
        #expect(line([inTime]).map(\.date) == [date(2026, 1, 1, 0), inTime.start, now])
        let late = [run(date(2026, 3, 10), 5, 0, 3000), run(date(2026, 4, 8), 5, 0, 2500),
                    run(date(2026, 5, 1), 10, 0, 5000)]
        // The opening runs are the 30 days from the first one.
        #expect(line(late).map(\.date) == late.map(\.start) + [now])
        #expect(line(late).map(\.value) == [575, 550, 525, 525])
    }

    @Test func monthOpensWithSevenDays() {
        let runs = [run(date(2026, 6, 2), 5, 0, 3000), run(date(2026, 6, 8), 5, 0, 2500),
                    run(date(2026, 6, 9), 10, 0, 4000)]
        #expect(line(runs, .month).map(\.value) == [550, 575, 550, 475, 475])
        #expect(line(runs, .month).first?.date == date(2026, 6, 1, 0))
        // June 9 is 7 days after the 2nd, so it isn't one of the opening runs.
        #expect(line([run(date(2026, 6, 9), 5, 0, 3000)], .month).first?.date == date(2026, 6, 9))
    }

    @Test func lastTwelveMonths() {
        let runs = [run(date(2025, 6, 20), 5, 0, 3000), run(date(2025, 7, 10), 5, 0, 2500),
                    run(date(2026, 3, 5), 10, 0, 5000)]
        let points = line(runs, .past12)
        #expect(points.map(\.date) == [date(2025, 6, 16, 0)] + runs.map(\.start) + [now])
        #expect(points.map(\.value) == [550, 575, 550, 525, 525])
    }

    @Test func thePreviousLineHasItsOwn() {
        let lastYear = [run(date(2025, 1, 5), 5, 0, 2400), run(date(2025, 3, 5), 5, 0, 2700)]
        let previous = stat(.pace, .year, lastYear + example, now).previous
        #expect(previous.first == LinePoint(date: date(2026, 1, 1, 0), value: 480))
        #expect(previous.map(\.value) == [480, 480, 510, 510])
        #expect(previous.last?.date == date(2027, 1, 1, 0))
    }

    @Test(arguments: Span.allCases) func alwaysEndsOnTheHeadline(span: Span) {
        let runs = DemoRuns.make(now: now, calendar: la)
        for count in [1, 2, 7, 40, runs.count] {
            let pace = stat(.pace, span, Array(runs.suffix(count)), now)
            #expect(pace.current.last?.value == pace.value)
        }
    }

    @Test func runsWithoutDistanceDontCount() {
        let treadmill = run(date(2026, 1, 1), 0, 0, 900)
        #expect(line([treadmill] + example) == line(example))
    }

    @Test func otherMetricsStartAtZero() {
        let distance = stat(.distance, .year, example, now)
        #expect(distance.current.first == LinePoint(date: date(2026, 1, 1, 0), value: 0))
        #expect(distance.current.count == 5)
    }
}
