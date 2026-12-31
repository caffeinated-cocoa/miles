import Foundation
import Testing

/// The pace line's head start from the 30 days before a period.
struct HeadStartTests {
    let now = date(2026, 6, 15)
    let head = run(date(2025, 12, 20), 10, 0, 6000)
    let runs = [
        run(date(2026, 1, 5), 5, 0, 2700),
        run(date(2026, 2, 5), 5, 0, 2700),
        run(date(2026, 3, 5), 10, 0, 5000),
    ]

    func line(_ runs: [Run], _ span: Span = .year) -> [LinePoint] {
        stat(.pace, span, runs, now).current
    }

    @Test func fadesOutAsMilesAreAdded() {
        let points = line([head] + runs)
        // The start, one point per run and now.
        #expect(points.map(\.date) == [date(2026, 1, 1, 0)] + runs.map(\.start) + [now])
        #expect(points.map(\.value) == [600, 570, 540, 520, 520])
    }

    @Test func isGoneByTheOnlyRun() {
        #expect(line([head, runs[0]]).map(\.value) == [600, 540, 540])
    }

    @Test func leavesTheHeadlineAndChangeAlone() {
        let with = stat(.pace, .year, [head] + runs, now)
        let without = stat(.pace, .year, runs, now)
        #expect(with.value == 520)
        #expect(with.value == without.value)
        #expect(with.current.last?.value == with.value)
        #expect(Inspection.value(.pace, .year, runs: [head] + runs, day: date(2026, 1, 5, 0), now: now, calendar: la) == 540)
    }

    @Test func countsOnlyTheThirtyDaysBeforeAndOnlyRunsWithDistance() {
        // 30 days before January 1 is December 2.
        let edge = [run(date(2025, 12, 1, 23, 59), 10, 0, 9000), run(date(2025, 12, 2, 0), 10, 0, 6000),
                    run(date(2025, 12, 9), 0, 0, 3600)]
        #expect(line(edge + runs).first == LinePoint(date: date(2026, 1, 1, 0), value: 600))
        let noDistance = run(date(2026, 1, 4), 0, 0, 3600)
        #expect(line([head, noDistance] + runs).map(\.value) == [600, 570, 540, 520, 520])
    }

    @Test func nothingWithoutRunsInThePeriod() {
        #expect(line([head]).isEmpty)
    }

    @Test func withoutOneStartsAtTheFifthRun() {
        let six = (1...6).map { run(date(2026, 3, $0), 1, 0, 600) }
        #expect(line(six).map(\.date) == [date(2026, 3, 5), date(2026, 3, 6), now])
        // With fewer than five, and in a month, at the first.
        #expect(line(Array(six.prefix(4))).first?.date == date(2026, 3, 1))
        let june = [run(date(2026, 6, 2), 1, 0, 600), run(date(2026, 6, 3), 1, 0, 540)]
        #expect(line(june, .month).first == LinePoint(date: date(2026, 6, 2), value: 600))
    }

    @Test func thePreviousLineHasItsOwn() {
        let older = run(date(2024, 12, 20), 10, 0, 6000)
        let lastYear = runs.map { run(date(2025, 3, $0.miles == 10 ? 9 : 2), $0.miles, 0, $0.seconds) }
        let previous = stat(.pace, .year, [older] + lastYear + runs, now).previous
        #expect(previous.first == LinePoint(date: date(2026, 1, 1, 0), value: 600))
        #expect(previous.last?.date == date(2027, 1, 1, 0))
        #expect(previous.last?.value == 520)
    }

    @Test func reachesBackFromAMonthAndTheLastTwelveMonths() {
        let may = run(date(2026, 5, 20), 10, 0, 6000)
        let june = run(date(2026, 6, 2), 5, 0, 2700)
        #expect(line([may, june], .month).map(\.value) == [600, 540, 540])
        // The last twelve months start on June 16, 2025.
        let before = run(date(2025, 6, 1), 10, 0, 6000)
        #expect(line([before, june], .past12).map(\.value) == [600, 540, 540])
    }
}
