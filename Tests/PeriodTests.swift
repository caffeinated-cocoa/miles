import Foundation
import Testing

/// Earlier years and months, which are complete.
struct EarlierPeriodTests {
    let now = date(2026, 6, 15)
    let runs = FixtureTests().runs

    func stat(_ metric: Metric, _ span: Span, _ period: Date, _ runs: [Run]? = nil, now: Date? = nil) -> Stat {
        Stat(metric, span, runs: runs ?? self.runs, now: now ?? self.now, calendar: la, in: period)
    }

    @Test func year2025() {
        let period = date(2025, 7, 1)
        let distance = stat(.distance, .year, period)
        #expect(distance.value == 28)
        #expect(distance.change == nil)
        #expect(distance.current.last == LinePoint(date: date(2026, 1, 1, 0), value: 28))
        #expect(stat(.elevation, .year, period).value == 1000)
        #expect(stat(.elevation, .year, period).change == nil)
        // 15720 s / 28 mi.
        #expect(Format.value(stat(.pace, .year, period).value, .pace) == "9'21\"/mi")
        #expect(stat(.pace, .year, period).change == nil)
    }

    @Test func january2026AgainstDecember() {
        let period = date(2026, 1, 20)
        #expect(stat(.distance, .month, period).value == 5)
        #expect(close(stat(.distance, .month, period).change, -0.5))
        #expect(stat(.elevation, .month, period).value == 100)
        #expect(close(stat(.elevation, .month, period).change, -0.75))
        #expect(Format.value(stat(.pace, .month, period).value, .pace) == "9'00\"/mi")
        #expect(stat(.pace, .month, period).change == 0)
    }

    @Test func march2026WithNoFebruary() {
        let distance = stat(.distance, .month, date(2026, 3, 9))
        #expect(distance.value == 10)
        #expect(distance.change == nil)
        #expect(distance.current.last == LinePoint(date: date(2026, 4, 1, 0), value: 10))
    }

    @Test func midnightAtTheEndBelongsToTheNextPeriod() {
        let runs = [run(date(2025, 12, 31, 23, 59, 59), 1), run(date(2026, 1, 1, 0), 2)]
        #expect(stat(.distance, .year, date(2025, 6, 1), runs).value == 1)
        #expect(stat(.distance, .month, date(2025, 12, 9), runs).value == 1)
        #expect(stat(.distance, .year, date(2026, 6, 1), runs).value == 2)
    }

    @Test func wholePreviousMonthWhateverItsLength() {
        // February 2026 against all 31 days of January, and April against all of March.
        let runs = [run(date(2026, 1, 31, 23), 4), run(date(2026, 2, 10), 2),
                    run(date(2026, 3, 31, 23), 5), run(date(2026, 4, 2), 10)]
        #expect(close(stat(.distance, .month, date(2026, 2, 1), runs).change, -0.5))
        #expect(close(stat(.distance, .month, date(2026, 4, 1), runs).change, 1))
        // March against February, which is shorter.
        #expect(close(stat(.distance, .month, date(2026, 3, 1), runs).change, 1.5))
    }

    @Test func leapYears() {
        let runs = [run(date(2023, 12, 31), 100), run(date(2024, 2, 29), 3), run(date(2024, 12, 31, 23), 7),
                    run(date(2025, 2, 28), 5)]
        #expect(stat(.distance, .year, date(2024, 1, 1), runs).value == 10)
        #expect(close(stat(.distance, .year, date(2024, 1, 1), runs).change, -0.9))
        #expect(close(stat(.distance, .year, date(2025, 1, 1), runs).change, -0.5))
        #expect(stat(.distance, .month, date(2024, 2, 1), runs).value == 3)
        #expect(Periods(.month, now: now, calendar: la, in: date(2024, 2, 1)).current
            == date(2024, 2, 1, 0)..<date(2024, 3, 1, 0))
        // Feb 29 shifts onto the next year's axis.
        let previous = stat(.distance, .year, date(2025, 1, 1), runs).previous
        #expect(previous.map(\.date) == previous.map(\.date).sorted())
        #expect(previous.last == LinePoint(date: date(2026, 1, 1, 0), value: 10))
    }

    @Test(arguments: Span.allCases, Metric.allCases) func theCurrentPeriodIsUnchanged(span: Span, metric: Metric) {
        let plain = Stat(metric, span, runs: runs, now: now, calendar: la)
        #expect(stat(metric, span, date(2026, 6, 1, 0), runs) == plain)
        #expect(stat(metric, span, now, runs) == plain)
    }

    @Test func availablePeriods() {
        let oldest = date(2025, 2, 1)
        #expect(Periods.available(.year, oldest: oldest, now: now, calendar: la)
            == [date(2026, 1, 1, 0), date(2025, 1, 1, 0)])
        // Every month from the first run to now, with or without runs.
        let months = Periods.available(.month, oldest: oldest, now: now, calendar: la)
        #expect(months.count == 17)
        #expect(months.first == date(2026, 6, 1, 0))
        #expect(months.last == date(2025, 2, 1, 0))
        #expect(months.contains(date(2026, 2, 1, 0)))
        #expect(Periods.available(.past12, oldest: oldest, now: now, calendar: la).isEmpty)
        // The current period is listed with no runs, and a future run adds nothing.
        #expect(Periods.available(.year, oldest: nil, now: now, calendar: la) == [date(2026, 1, 1, 0)])
        #expect(Periods.available(.year, oldest: date(2027, 1, 1), now: now, calendar: la) == [date(2026, 1, 1, 0)])
        // A year with no runs between two with them.
        #expect(Periods.available(.year, oldest: date(2023, 12, 31, 23), now: now, calendar: la).count == 4)
    }

    @Test func runsNeededForAPickedPeriod() {
        // March 2025, February before it, and the 30 days before that.
        let month = Periods(.month, now: now, calendar: la, in: date(2025, 3, 10))
        #expect(month.needed(calendar: la) == date(2025, 1, 2, 0)..<date(2025, 4, 1, 0))
        let year = Periods(.year, now: now, calendar: la, in: date(2022, 7, 1))
        #expect(year.needed(calendar: la) == date(2020, 12, 2, 0)..<date(2023, 1, 1, 0))
    }

    @Test func rollingOverToANewMonthAndYear() {
        let later = date(2027, 1, 1, 0)
        // Showing the current period: it moves on.
        #expect(Format.dates(.month, now: later, calendar: la) == "January 2027")
        #expect(Format.dates(.year, now: later, calendar: la) == "2027")
        // An earlier choice stays put, and becomes complete once it is over.
        #expect(Format.dates(.month, now: later, calendar: la, in: date(2026, 3, 15)) == "March 2026")
        #expect(Format.dates(.year, now: later, calendar: la, in: date(2026, 6, 29)) == "2026")
        #expect(Periods(.year, now: later, calendar: la, in: date(2026, 1, 1)).cutoff == date(2026, 1, 1, 0))
    }

    @Test func draggingAnEarlierPeriod() {
        let period = date(2025, 7, 1)
        func day(_ date: Date) -> Date { Inspection.day(at: date, .year, now: now, calendar: la, in: period) }
        #expect(day(date(2024, 6, 1)) == date(2025, 1, 1, 0))
        #expect(day(date(2026, 1, 1, 0)) == date(2025, 12, 31, 0))
        #expect(Inspection.value(.distance, .year, runs: runs, day: date(2025, 6, 10, 0), now: now, calendar: la, in: period) == 12)
        #expect(Inspection.value(.distance, .year, runs: runs, day: date(2025, 12, 31, 0), now: now, calendar: la, in: period) == 28)
    }

    @Test func labels() {
        #expect(Format.day(date(2025, 6, 15, 0), now: now, calendar: la, span: .year) == "Jun 15")
        #expect(Format.day(date(2025, 6, 15, 0), now: now, calendar: la, span: .month) == "Jun 15")
        #expect(Format.day(date(2025, 6, 15, 0), now: now, calendar: la, span: .past12) == "Jun 15, 2025")
    }
}
